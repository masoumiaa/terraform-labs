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

resource "random_id" "project" {
  byte_length = 4
}

resource "local_file" "first" {
  filename = "${path.module}/first.txt"
  content  = "Project ID: ${random_id.project.hex}"
}

resource "local_file" "second" {
  filename = "${path.module}/second.txt"
  content  = "Depends on: ${local_file.first.filename}"
}
