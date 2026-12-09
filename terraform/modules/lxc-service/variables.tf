variable "node_name" {
  description = "Proxmox node that hosts the container."
  type        = string
}

variable "vm_id" {
  description = "Container ID. One service per container."
  type        = number
}

variable "hostname" {
  description = "Container hostname, usually the service name."
  type        = string
}

variable "description" {
  description = "Free-text note shown in the Proxmox UI."
  type        = string
  default     = "Managed by Terraform"
}

variable "tags" {
  description = "Proxmox tags."
  type        = list(string)
  default     = []
}

variable "template_file_id" {
  description = "OS template, e.g. local:vztmpl/ubuntu-24.04-standard_24.04-2_amd64.tar.zst."
  type        = string
}

variable "os_type" {
  description = "Template OS type as Proxmox knows it."
  type        = string
  default     = "ubuntu"
}

variable "cores" {
  description = "CPU cores. Fixed limit, not a share."
  type        = number
  default     = 2
}

variable "memory_mb" {
  description = "Memory limit in MB."
  type        = number
  default     = 2048
}

variable "swap_mb" {
  description = "Swap in MB. 0 keeps a leaking service from hiding in swap."
  type        = number
  default     = 0
}

variable "disk_datastore" {
  description = "Datastore for the root disk."
  type        = string
  default     = "local-lvm"
}

variable "disk_gb" {
  description = "Root disk size in GB."
  type        = number
  default     = 16
}

variable "bridge" {
  description = "Bridge the container is attached to."
  type        = string
  default     = "vmbr1"
}

variable "ipv4_cidr" {
  description = "Static address in CIDR notation, e.g. 10.10.0.21/24."
  type        = string
}

variable "ipv4_gateway" {
  description = "Default gateway."
  type        = string
}

variable "ssh_public_keys" {
  description = "Keys allowed to log in as root. No password is set, so login is key-only."
  type        = list(string)

  validation {
    condition     = length(var.ssh_public_keys) > 0
    error_message = "At least one SSH public key is required: the container has no password."
  }
}

variable "nesting" {
  description = "Allow nested containers (needed for Docker inside LXC)."
  type        = bool
  default     = false
}

variable "start_on_boot" {
  description = "Start the container when the host boots."
  type        = bool
  default     = true
}

variable "firewall_rules" {
  description = <<-EOT
    Inbound rules. Everything not listed is dropped.
    Each rule: { port = "8080", proto = "tcp", source = "10.10.0.5", comment = "..." }.
    source may be omitted to allow any address.
  EOT
  type = list(object({
    port    = string
    proto   = optional(string, "tcp")
    source  = optional(string)
    comment = optional(string, "")
  }))
  default = []
}

variable "admin_sources" {
  description = "Addresses allowed to reach SSH (port 22)."
  type        = list(string)
  default     = []
}
