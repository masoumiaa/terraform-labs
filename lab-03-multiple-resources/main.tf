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

locals {
  project_name = "terraform-lab-03"
  timestamp    = formatdate("YYYY-MM-DD-hhmm", timestamp())
  environment  = "development"
}

resource "random_id" "server" {
  byte_length = 8
}

resource "random_pet" "server_name" {
  length    = 2
  separator = "-"
}

resource "local_file" "config" {
  filename = "${path.module}/config.txt"
  content  = "Server: ${random_pet.server_name.id}\nID: ${random_id.server.hex}\nProject: ${local.project_name}"
  file_permission = "0644"
}
