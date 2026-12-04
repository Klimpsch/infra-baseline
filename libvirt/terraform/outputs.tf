output "vm_ips" {
  description = "IPv4 address of each VM."
  value       = local.vm_ips
}

# Rendered straight into an Ansible YAML inventory:
#   terraform output -raw ansible_inventory > ../ansible/inventory/hosts.yml
output "ansible_inventory" {
  value = yamlencode({
    all = {
      children = {
        debian_vms = {
          hosts = {
            for name, ip in local.vm_ips : name => { ansible_host = ip }
          }
          vars = {
            ansible_user = var.admin_user
          }
        }
      }
    }
  })
}
