output "vm_ids" {
  value = { for k, v in proxmox_virtual_environment_vm.this : k => v.id }
}

output "vm_passwords" {
  value     = { for k, v in random_password.vm : k => v.result }
  sensitive = true
}

output "lxc_ids" {
  value = { for k, v in proxmox_virtual_environment_container.this : k => v.id }
}

output "lxc_passwords" {
  value     = { for k, v in random_password.lxc : k => v.result }
  sensitive = true
}