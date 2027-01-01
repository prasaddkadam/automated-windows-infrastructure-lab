
resource "proxmox_virtual_environment_vm" "dc01" {
  name        = "DC01"
  description = "Windows Server 2025 - Active Directory and DNS"

  node_name = var.proxmox_node_name
  vm_id     = 201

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
  }
}
