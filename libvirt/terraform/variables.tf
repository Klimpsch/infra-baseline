variable "libvirt_uri" {
  description = "libvirt connection URI (NAT 'default' network)"
  type        = string
  default     = "qemu:///system"
}

variable "pool" {
  description = "libvirt storage pool for images and disks."
  type        = string
  default     = "images"
}

variable "network" {
  description = "libvirt network"
  type        = string
  default     = "default"
}

variable "base_image_url" {
  description = "Ubuntu cloud image"
  type        = string
  default = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
}

variable "admin_user" {
  description = "User created by cloud-init that Ansible connects as"
  type        = string
  default     = "ansible"
}

variable "ssh_public_key_path" {
  description = "Public key injected for admin_user"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "vms" {
  description = "VMs to create, keyed by hostname"
  type = map(object({
    vcpus     = number
    memory_mb = number
    disk_gb   = number
  }))
  default = {
    "ubuntu-01" = { vcpus = 2, memory_mb = 2048, disk_gb = 20 }
  }
}
