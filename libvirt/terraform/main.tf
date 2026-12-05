locals {
  ssh_public_key = trimspace(file(pathexpand(var.ssh_public_key_path)))
}



# 1. Base image: downloaded once into the pool, shared read-only by all VMs
resource "libvirt_volume" "ubuntu_base" {
  name = basename(var.base_image_url)
  pool = var.pool

  target = {
    format = { type = "qcow2" }
  }

  create = {
    content = {
      url = var.base_image_url
    }
  }
}

# 2. Per-VM root disk: thin copy-on-write overlay on top of the base image
#    cloud-init's growpart expands the root partition to fill `capacity`.
resource "libvirt_volume" "root" {
  for_each = var.vms

  name     = "${each.key}-root.qcow2"
  pool     = var.pool
  capacity = each.value.disk_gb * 1024 * 1024 * 1024 # bytes

  target = {
    format = { type = "qcow2" }
  }

  backing_store = {
    path   = libvirt_volume.ubuntu_base.path
    format = { type = "qcow2" }
  }
}

# 3. cloud-init NoCloud seed (ISO labelled "cidata"), built by the provider

resource "libvirt_cloudinit_disk" "seed" {
  for_each = var.vms

  name = "${each.key}-seed"

  user_data = templatefile("${path.module}/templates/user-data.yaml.tftpl", {
    hostname       = each.key
    admin_user     = var.admin_user
    ssh_public_key = local.ssh_public_key
  })

  meta_data = yamlencode({
    "instance-id"    = each.key
    "local-hostname" = each.key
  })

  network_config = yamlencode({
    version = 2
    ethernets = {
      primary = {
        match = { name = "en*" } # virtio NIC on q35 shows up as enp1s0
        dhcp4 = true
      }
    }
  })
}

# Upload the generated ISO into the pool so the domain can reference it.
resource "libvirt_volume" "seed" {
  for_each = var.vms

  name = "${each.key}-seed.iso"
  pool = var.pool

  create = {
    content = {
      url = libvirt_cloudinit_disk.seed[each.key].path
    }
  }
}

# 4. The VM
resource "libvirt_domain" "vm" {
  for_each = var.vms

  name      = each.key
  type      = "kvm"
  vcpu      = each.value.vcpus
  memory    = each.value.memory_mb * 1024 # KiB
  running   = true
  autostart = false

  cpu = {
    mode = "host-passthrough"
  }

  features = {
    acpi = true
    apic = {}
  }

  os = {
    type         = "hvm"
    type_arch    = "x86_64"
    type_machine = "q35"
    boot_devices = [{ dev = "hd" }]
  }

  devices = {
    disks = [
      # Root disk
      {
        source = {
          volume = {
            pool   = libvirt_volume.root[each.key].pool
            volume = libvirt_volume.root[each.key].name
          }
        }
        target = { dev = "vda", bus = "virtio" }
        driver = { type = "qcow2", discard = "unmap" }
      },
      # cloud-init seed. Attached as a *virtio disk*, not a SATA CD-ROM:
      # the genericcloud kernel has no AHCI driver, so a SATA CD-ROM is invisible.
      {
        source = {
          volume = {
            pool   = libvirt_volume.seed[each.key].pool
            volume = libvirt_volume.seed[each.key].name
          }
        }
        target    = { dev = "vdb", bus = "virtio" }
        driver    = { type = "raw" }
        read_only = true
      },
    ]

    interfaces = [
      {
        model = { type = "virtio" }
        source = {
          network = { network = var.network }
        }
        # Block until libvirt's dnsmasq has handed out a lease,
        # so the IP is known when `apply` finishes.
        #wait_for_ip = {
        #  timeout = 300
        #  source  = "lease"
        #}
      }
    ]

    # Local-only VNC console for troubleshooting: `virt-viewer <name>`
    graphics = [
      {
        vnc = {
          auto_port = true
          listen    = "127.0.0.1"
        }
      }
    ]
  }
}

# 5. Read back the DHCP lease for each VM
data "libvirt_domain_interface_addresses" "vm" {
  for_each = libvirt_domain.vm

  domain = each.value.name # data source accepts UUID or name
  source = "lease"
}

locals {
  vm_ips = {
    for name, d in data.libvirt_domain_interface_addresses.vm :
    name => try(
      one([for a in d.interfaces[0].addrs : a.addr if a.type == "ipv4"]),
      null
    )
  }
}
