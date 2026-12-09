output "vm_id" {
  description = "Container ID."
  value       = proxmox_virtual_environment_container.this.vm_id
}

output "ipv4_address" {
  description = "Address the service listens on, without the prefix length."
  value       = split("/", var.ipv4_cidr)[0]
}
