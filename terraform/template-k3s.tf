resource "proxmox_virtual_environment_download_file" "ubuntu_2604_img" {
  content_type = "iso" # Proxmox 8.2+ で import が有効な場合は "import"
  datastore_id = "local"
  node_name    = "betelgeuse"
  url          = "https://cloud-images.ubuntu.com/resolute/current/resolute-server-cloudimg-amd64.img"
  file_name    = "resolute-server-cloudimg-amd64.img"
}

resource "proxmox_virtual_environment_vm" "ubuntu_template" {
  name      = "ubuntu-2604-cloudinit"
  node_name = "betelgeuse"
  vm_id     = 9001
  template  = true
  started   = false

  cpu {
    cores = 2
  }
  memory {
    dedicated = 2048
  }
  agent {
    enabled = true
  }
  serial_device {}
  vga {
    type = "serial0"
  }

  scsi_hardware = "virtio-scsi-pci"
  disk {
    datastore_id = "local-lvm"
    file_id      = proxmox_virtual_environment_download_file.ubuntu_2604_img.id
    interface    = "scsi0"
    size         = 32
  }

  initialization {
    datastore_id = "local-lvm"
    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }
  }

  network_device {
    bridge = "vmbr0"
    model  = "virtio"
  }

  boot_order = ["scsi0"]
}
