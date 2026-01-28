output "file_path" {
  description = "The full path of the created file"
  value       = local_file.example.filename
}

output "file_content" {
  description = "The content of the file"
  value       = local_file.example.content
}

output "file_id" {
  description = "The ID of the file resource"
  value       = local_file.example.id
}

output "backup_created" {
  description = "Whether backup file was created"
  value       = var.enable_backup
}
