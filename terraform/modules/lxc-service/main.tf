resource "proxmox_virtual_environment_container" "this" {
  node_name     = var.node_name
  vm_id         = var.vm_id
  description   = var.description
  tags          = var.tags
  unprivileged  = true
  start_on_boot = var.start_on_boot
  started       = true

  operating_system {
    template_file_id = var.template_file_id
    type             = var.os_type
  }

  cpu {
    cores = var.cores
  }

  memory {
    dedicated = var.memory_mb
    swap      = var.swap_mb
  }

  disk {
    datastore_id = var.disk_datastore
    size         = var.disk_gb
  }

  network_interface {
    name     = "eth0"
    bridge   = var.bridge
    firewall = true
  }

  initialization {
    hostname = var.hostname

    ip_config {
      ipv4 {
        address = var.ipv4_cidr
        gateway = var.ipv4_gateway
      }
    }

    user_account {
      keys = var.ssh_public_keys
    }
  }

  features {
    nesting = var.nesting
  }

  lifecycle {
    # A new template version must not silently recreate a running service.
    ignore_changes = [operating_system[0].template_file_id]
  }
}

resource "proxmox_virtual_environment_firewall_options" "this" {
  node_name    = var.node_name
  container_id = proxmox_virtual_environment_container.this.vm_id

  enabled       = true
  input_policy  = "DROP"
  output_policy = "ACCEPT"
}

resource "proxmox_virtual_environment_firewall_rules" "this" {
  node_name    = var.node_name
  container_id = proxmox_virtual_environment_container.this.vm_id

  dynamic "rule" {
    for_each = var.admin_sources
    content {
      type    = "in"
      action  = "ACCEPT"
      proto   = "tcp"
      dport   = "22"
      source  = rule.value
      comment = "ssh"
    }
  }

  dynamic "rule" {
    for_each = var.firewall_rules
    content {
      type    = "in"
      action  = "ACCEPT"
      proto   = rule.value.proto
      dport   = rule.value.port
      source  = rule.value.source
      comment = rule.value.comment
    }
  }

  depends_on = [proxmox_virtual_environment_firewall_options.this]
}
