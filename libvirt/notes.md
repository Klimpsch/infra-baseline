edit /etc/libvirt/qemu.conf and change security_driver from "selinux" to "none" for testing


Add to main.tf for libvirt to work, or vms will not boot
  features = {
    acpi = true
    apic = {}
  }

