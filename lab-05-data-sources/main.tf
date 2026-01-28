terraform {
  required_version = ">= 1.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

resource "local_file" "source" {
  filename = "${path.module}/source.txt"
  content  = "This is source data that will be read by a data source."
}

data "local_file" "read_source" {
  filename   = local_file.source.filename
  depends_on = [local_file.source]
}

resource "local_file" "output" {
  filename = "${path.module}/output.txt"
  content  = "Read from data source: ${data.local_file.read_source.content}"
}
