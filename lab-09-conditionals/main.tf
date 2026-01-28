terraform {
  required_version = ">= 1.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

variable "environment" {
  default = "development"
}

variable "enable_ssl" {
  type    = bool
  default = false
}

locals {
  is_production = var.environment == "production"
  port = var.enable_ssl ? (local.is_production ? 443 : 8443) : (local.is_production ? 80 : 8080)
}

resource "local_file" "config" {
  filename = "${path.module}/config.txt"
  content  = "Environment: ${var.environment}\nPort: ${local.port}\nSSL: ${var.enable_ssl}"
}

resource "local_file" "production_only" {
  count    = local.is_production ? 1 : 0
  filename = "${path.module}/production.txt"
  content  = "This is a production environment"
}
