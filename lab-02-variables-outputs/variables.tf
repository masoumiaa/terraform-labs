variable "filename" {
  description = "The name of the file to create"
  type        = string
  default     = "output.txt"
}

variable "content" {
  description = "The content of the file"
  type        = string
  default     = "This is default content"
}

variable "file_permission" {
  description = "Unix file permission"
  type        = string
  default     = "0644"
}

variable "student_name" {
  description = "Name of the student"
  type        = string
}

variable "enable_backup" {
  description = "Whether to create a backup file"
  type        = bool
  default     = false
}
