resource "proxmox_virtual_environment_container" "blocky" {
  node_name = "betelgeuse"
  vm_id     = 107

  initialization {
    hostname = "dns-blocky"
    ip_config {
      ipv4 {
        address = "192.168.0.107/24"
        gateway = "192.168.0.254"
      }
    }
    user_account {
      keys = [file("~/.ssh/id_ed25519.pub")]
    }
  }

  cpu {
    cores = 1
  }
  memory {
    dedicated = 512 # Blockyは非常に軽量なため512MBで十分
  }
  disk {
    datastore_id = "local-lvm"
    size         = 4
  }
  operating_system {
    template_file_id = proxmox_virtual_environment_download_file.debian_13_lxc.id
    type             = "debian"
  }
  network_interface {
    name   = "eth0"
    bridge = "vmbr0"
  }
  unprivileged = true
  features {
    nesting = true
  }
}

resource "proxmox_virtual_environment_download_file" "debian_13_lxc" {
  content_type = "vztmpl"
  datastore_id = "local"
  node_name    = "betelgeuse"
  url          = "http://download.proxmox.com/images/system/debian-13-standard_13.6-1_amd64.tar.zst"
}
