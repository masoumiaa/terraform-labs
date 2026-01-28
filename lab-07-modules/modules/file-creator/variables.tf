variable "filename" {
  description = "Name of the file to create"
  type        = string
}

variable "content" {
  description = "Content of the file"
  type        = string
}

variable "output_directory" {
  description = "Directory where file will be created"
  type        = string
  default     = "."
}

variable "file_permission" {
  description = "File permission in octal"
  type        = string
  default     = "0644"
}
