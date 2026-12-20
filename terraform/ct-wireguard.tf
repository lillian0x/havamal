resource "proxmox_virtual_environment_container" "wireguard" {
  node_name     = "betelgeuse"
  vm_id         = 106
  unprivileged  = true
  start_on_boot = true

  cpu {
    cores = 1
  }

  memory {
    dedicated = 256
    swap      = 512
  }

  disk {
    datastore_id = "local-lvm"
    size         = 4
  }

  features {
    nesting = true
  }

  network_interface {
    name   = "eth0"
    bridge = "vmbr0"
  }

  operating_system {
    template_file_id = proxmox_virtual_environment_download_file.debian_13_lxc.id
    type             = "debian"
  }

  initialization {
    hostname = "wireguard"

    ip_config {
      ipv4 {
        address = "192.168.0.106/24"
        gateway = "192.168.0.254"
      }
      ipv6 {
        address = "auto"
      }
    }
    user_account {
      keys = [file("~/.ssh/id_ed25519.pub")]
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}
