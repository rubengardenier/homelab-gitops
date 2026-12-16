terraform {
  required_version = ">= 1.5.0"

  required_providers {
    talos = {
      source  = "siderolabs/talos"
      version = "~> 0.12" # 0.12 ships the Talos v1.14 SDK (multi-document config)
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}
