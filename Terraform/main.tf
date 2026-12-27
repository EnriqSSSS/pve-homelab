locals {
  node_name = var.node_name
  bridge    = var.bridge
  iso_store = proxmox_storage_directory.local.id
  vm_store  = proxmox_storage_lvmthin.local_lvm.id

  vms = {
    ubuntu = {
      name           = "ubuntu-vm"
      cores          = 1
      memory         = 1024
      disk_size      = 5
      image_file_id  = proxmox_download_file.ubuntu_vm.id
      iso_file_id    = null
      username       = "ubuntu"
      started        = false
      bridges        = [local.bridge]
    }
    pfsense = {
      name           = "pfsense-server"
      cores          = 2
      memory         = 1024
      disk_size      = 5
      image_file_id  = null
      iso_file_id    = proxmox_download_file.pfsense_vm.id
      username       = "root"
      started        = false
      bridges        = [local.bridge]
    }
  }

  lxcs = {
    ubuntu = {
      name             = "ubuntu-lxc"
      cores            = 1
      memory           = 512
      swap             = 512
      disk_size        = 5
      template_file_id = proxmox_download_file.ubuntu_lxc.id
      started          = false
      bridge           = local.bridge
    }
  }
}

# --------------------------------------------------
# Storage & Images
# --------------------------------------------------

resource "proxmox_storage_directory" "local" {
  id      = "local2"
  path    = "/var/lib/vz"
  nodes   = [local.node_name]
  content = ["iso", "vztmpl", "backup", "import"]
}

resource "proxmox_storage_lvmthin" "local_lvm" {
  id           = "local-lvm"
  nodes        = [local.node_name]
  volume_group = "pve"
  thin_pool    = "data"
  content      = ["rootdir", "images"]
}

resource "proxmox_download_file" "ubuntu_vm" {
  content_type = "import"
  datastore_id = local.iso_store
  node_name    = local.node_name
  url          = "https://cloud-images.ubuntu.com/resolute/current/resolute-server-cloudimg-amd64.img"
  file_name    = "ubuntu-26-cloudimg-amd64.qcow2"
}

resource "proxmox_download_file" "pfsense_vm" {
  content_type          = "iso"
  datastore_id          = local.iso_store
  node_name             = local.node_name
  upload_timeout        = 5400
  overwrite             = false
  url                   = "https://files.netgate.com/firmware/beta/snapshots/installer/netgate-installer-26.10-RC-amd64-20261218-1846.iso.gz"
  file_name             = "netgate-installer-26.10-RC-amd64-20261218-1846.iso"
  decompression_algorithm = "gz"
}

resource "proxmox_download_file" "ubuntu_lxc" {
  content_type = "vztmpl"
  datastore_id = local.iso_store
  node_name    = local.node_name
  url          = "http://download.proxmox.com/images/system/ubuntu-26.10-standard_26.10-1_amd64.tar.zst"
  file_name    = "ubuntu-26-standard_26.10-1_amd64.tar.zst"
}

# --------------------------------------------------
# VMs
# --------------------------------------------------

resource "random_password" "vm" {
  for_each         = local.vms
  length           = 32
  special          = true
  override_special = "_%@"
}

resource "tls_private_key" "vm" {
  for_each  = local.vms
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "proxmox_virtual_environment_vm" "this" {
  for_each        = local.vms
  name            = each.value.name
  node_name       = local.node_name
  started         = each.value.started
  stop_on_destroy = true
  keyboard_layout = "pt-br"

  cpu {
    cores = each.value.cores
  }

  memory {
    dedicated = each.value.memory
  }

  dynamic "network_device" {
    for_each = each.value.bridges
    content {
      bridge = network_device.value
    }
  }

  disk {
    datastore_id = local.vm_store
    import_from  = each.value.image_file_id
    interface    = "virtio0"
    iothread     = true
    discard      = "on"
    size         = each.value.disk_size
  }

  dynamic "cdrom" {
    for_each = each.value.iso_file_id != null ? [each.value.iso_file_id] : []
    content {
      file_id   = cdrom.value
      interface = "ide3"
    }
  }

  initialization {
    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }
    user_account {
      username = each.value.username
      keys     = [trimspace(tls_private_key.vm[each.key].public_key_openssh)]
      password = random_password.vm[each.key].result
    }
  }

  operating_system {
    type = "l26"
  }
}

# --------------------------------------------------
# LXCs
# --------------------------------------------------

resource "random_password" "lxc" {
  for_each         = local.lxcs
  length           = 32
  special          = true
  override_special = "_%@"
}

resource "tls_private_key" "lxc" {
  for_each  = local.lxcs
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "proxmox_virtual_environment_container" "this" {
  for_each     = local.lxcs
  node_name    = local.node_name
  started      = each.value.started
  unprivileged = true

  cpu {
    cores = each.value.cores
  }

  memory {
    dedicated = each.value.memory
    swap      = each.value.swap
  }

  features {
    nesting = false
  }

  network_interface {
    name   = "eth0"
    bridge = each.value.bridge
  }

  disk {
    datastore_id = local.vm_store
    size         = each.value.disk_size
  }

  operating_system {
    template_file_id = each.value.template_file_id
    type             = "ubuntu"
  }

  initialization {
    hostname = each.value.name
    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }
    user_account {
      keys     = [trimspace(tls_private_key.lxc[each.key].public_key_openssh)]
      password = random_password.lxc[each.key].result
    }
  }

  startup {
    order      = "3"
    up_delay   = "60"
    down_delay = "60"
  }
}