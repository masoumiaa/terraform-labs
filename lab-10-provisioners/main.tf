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

resource "random_id" "example" {
  byte_length = 4
  
  provisioner "local-exec" {
    command = "echo Resource created with ID: ${self.hex}"
  }
  
  provisioner "local-exec" {
    when    = destroy
    command = "echo Resource with ID ${self.hex} is being destroyed"
  }
}

resource "local_file" "example" {
  filename = "${path.module}/example.txt"
  content  = "ID: ${random_id.example.hex}"
  
  provisioner "local-exec" {
    command = "echo File created: ${self.filename}"
  }
}
