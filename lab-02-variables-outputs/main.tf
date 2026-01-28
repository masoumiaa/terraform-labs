terraform {
  required_version = ">= 1.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

resource "local_file" "example" {
  filename        = "${path.module}/${var.filename}"
  content         = "${var.content}\n\nCreated by: ${var.student_name}"
  file_permission = var.file_permission
}

resource "local_file" "backup" {
  count           = var.enable_backup ? 1 : 0
  filename        = "${path.module}/${var.filename}.backup"
  content         = "Backup: ${var.content}"
  file_permission = var.file_permission
}
