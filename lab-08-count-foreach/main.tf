terraform {
  required_version = ">= 1.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

variable "count_example" {
  default = 3
}

resource "local_file" "count_files" {
  count    = var.count_example
  filename = "${path.module}/count-${count.index}.txt"
  content  = "File number ${count.index}"
}

variable "foreach_example" {
  default = ["dev", "staging", "prod"]
}

resource "local_file" "foreach_files" {
  for_each = toset(var.foreach_example)
  filename = "${path.module}/env-${each.key}.txt"
  content  = "Environment: ${each.key}"
}
