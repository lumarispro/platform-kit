# Two identical web containers on one Proxmox node, reachable only from the
# load balancer. Copy terraform.tfvars.example to terraform.tfvars and fill it in.

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = ">= 0.66.0"
    }
  }
}

provider "proxmox" {
  endpoint  = var.proxmox_endpoint
  api_token = var.proxmox_api_token
  insecure  = false
}

variable "proxmox_endpoint" {
  type = string
}

variable "proxmox_api_token" {
  type      = string
  sensitive = true
}

variable "node_name" {
  type = string
}

variable "ssh_public_keys" {
  type = list(string)
}

variable "load_balancer" {
  description = "Address of the load balancer in front of the pair."
  type        = string
}

variable "admin_sources" {
  type    = list(string)
  default = []
}

locals {
  web = {
    "web-a" = { vm_id = 211, ip = "10.10.0.21" }
    "web-b" = { vm_id = 212, ip = "10.10.0.22" }
  }
}

module "web" {
  source   = "../../modules/lxc-service"
  for_each = local.web

  node_name        = var.node_name
  vm_id            = each.value.vm_id
  hostname         = each.key
  tags             = ["web", "example"]
  template_file_id = "local:vztmpl/ubuntu-24.04-standard_24.04-2_amd64.tar.zst"

  cores     = 2
  memory_mb = 2048
  disk_gb   = 16

  ipv4_cidr    = "${each.value.ip}/24"
  ipv4_gateway = "10.10.0.1"

  ssh_public_keys = var.ssh_public_keys
  admin_sources   = var.admin_sources

  firewall_rules = [
    { port = "8080", source = var.load_balancer, comment = "http from load balancer" },
  ]
}

output "web_addresses" {
  value = { for name, m in module.web : name => m.ipv4_address }
}
