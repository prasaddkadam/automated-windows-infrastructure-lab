resource "proxmox_virtual_environment_vm" "windows_baseline" {
  name        = "WIN2025-BASE"
  description = "Windows Server 2025 baseline - managed by Terraform"

  node_name = var.proxmox_node_name
  vm_id     = 100

  tags = ["terraform", "windows", "lab"]

  bios    = "ovmf"
  machine = "pc-q35-11.1"

  operating_system {
    type = "win11"
  }

  cpu {
    cores = 2
    type  = "x86-64-v2-AES"
  }

  memory {
    dedicated = 4096
  }

  scsi_hardware = "virtio-scsi-single"

  disk {
    datastore_id = "local-lvm"
    interface    = "scsi0"
    size         = 55
    iothread     = true
    discard      = "on"
  }

  efi_disk {
    datastore_id      = "local-lvm"
    type              = "4m"
    pre_enrolled_keys = false
  }

  cdrom {
    file_id   = "none"
    interface = "ide2"
  }


  boot_order = ["scsi0", "ide2"]

  network_device {
    bridge = "vmbr0"
    model  = "virtio"
  }

  agent {
    enabled = true
  }

  started  = false
  template = true
  on_boot  = false
}
