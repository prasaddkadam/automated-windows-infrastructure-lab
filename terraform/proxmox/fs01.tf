
resource "proxmox_virtual_environment_vm" "fs01" {
  name        = "FS01"
  description = "Windows Server 2025 - Domain Member and File Services"

  node_name = var.proxmox_node_name
  vm_id     = 202

  tags = ["terraform", "windows", "infrastructure"]

  clone {
    vm_id = proxmox_virtual_environment_vm.windows_baseline.vm_id
    full  = true
  }

  bios = "ovmf"

  cpu {
    cores = 2
    type  = "x86-64-v2-AES"
  }

  memory {
    dedicated = 4096
  }

  agent {
    enabled = true
  }

  started = true
  on_boot = true

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [disk]
  }

}
