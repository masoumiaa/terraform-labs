terraform {
  required_version = ">= 1.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

variable "resource_count" {
  default = 3
}

resource "random_id" "servers" {
  count       = var.resource_count
  byte_length = 4
}

resource "local_file" "configs" {
  count    = var.resource_count
  filename = "${path.module}/server-${count.index}.conf"
  content  = "Server ${count.index} ID: ${random_id.servers[count.index].hex}"
}
