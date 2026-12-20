variable "k3s_nodes" {
  type = map(object({
    vm_id               = number
    ip_mgmt             = string
    ip_nfs              = string
    role                = string
    cores               = number
    memory              = number
    disk_size           = number
    keepalived_state    = string
    keepalived_priority = number
  }))
  default = {
    "k3s-master-1" = {
      vm_id               = 102,
      ip_mgmt             = "192.168.0.102",
      ip_nfs              = "192.168.10.102",
      role                = "init",
      cores               = 2,
      memory              = 8192,
      disk_size           = 100
      keepalived_state    = "MASTER"
      keepalived_priority = 101
    }
    "k3s-master-2" = {
      vm_id               = 110,
      ip_mgmt             = "192.168.0.110",
      ip_nfs              = "192.168.10.110",
      role                = "join",
      cores               = 2,
      memory              = 8192,
      disk_size           = 100
      keepalived_state    = "BACKUP"
      keepalived_priority = 100
    }
    "k3s-master-3" = {
      vm_id               = 108,
      ip_mgmt             = "192.168.0.108",
      ip_nfs              = "192.168.10.108",
      role                = "join",
      cores               = 2,
      memory              = 8192,
      disk_size           = 100
      keepalived_state    = "BACKUP"
      keepalived_priority = 99
    }
  }
}

resource "proxmox_virtual_environment_file" "k3s_cloud_init" {
  for_each     = var.k3s_nodes
  content_type = "snippets"
  datastore_id = "local"
  node_name    = "betelgeuse"

  source_raw {
    file_name = "k3s-${each.key}.yaml"
    data = templatefile("${path.module}/k3s-cloud-init.yaml.tfpl", {
      hostname       = each.key
      ssh_user       = "ubuntu"
      ssh_public_key = file("~/.ssh/id_ed25519.pub")
    })
  }
}

resource "proxmox_virtual_environment_vm" "k3s_node" {
  for_each  = var.k3s_nodes
  name      = each.key
  node_name = "betelgeuse"
  vm_id     = each.value.vm_id

  clone {
    vm_id = proxmox_virtual_environment_vm.ubuntu_template.vm_id
  }

  cpu {
    cores = each.value.cores
  }
  memory {
    dedicated = each.value.memory
  }

  disk {
    datastore_id = "local-lvm"
    interface    = "scsi0"
    size         = each.value.disk_size
  }

  network_device {
    bridge = "vmbr0"
    model  = "virtio"
  }
  network_device {
    bridge = "vmbr1"
    model  = "virtio"
  }

  initialization {
    user_data_file_id = proxmox_virtual_environment_file.k3s_cloud_init[each.key].id
    ip_config {
      ipv4 {
        address = "${each.value.ip_mgmt}/24"
        gateway = "192.168.0.254"
      }
    }
    ip_config {
      ipv4 {
        address = "${each.value.ip_nfs}/24"
      }
    }
  }
}

resource "local_file" "k3s_ansible_inventory" {
  filename = "${path.module}/../ansible/k3s/inventory.yaml"
  content = yamlencode({
    all = {
      children = {
        k3s_servers = {
          hosts = {
            for name, node in var.k3s_nodes : name => {
              ansible_host        = node.ip_mgmt
              ansible_user        = "ubuntu"
              k3s_role            = node.role
              k3s_internal_ip     = node.ip_mgmt
              k3s_flannel_iface   = "eth0"
              keepalived_state    = node.keepalived_state
              keepalived_priority = node.keepalived_priority
            }
          }
        }
      }
    }
  })
}
