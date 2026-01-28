terraform {
  required_version = ">= 1.0"
}

module "example" {
  source = "./modules/file-creator"
  
  filename         = "example.txt"
  content          = "Hello from Terraform module!"
  output_directory = path.module
}
