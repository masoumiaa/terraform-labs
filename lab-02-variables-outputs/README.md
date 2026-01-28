# Lab 02: Variables and Outputs

## Objective

In this lab, you will:
- Learn how to use input variables to make configurations flexible
- Understand different variable types and default values
- Use output values to display information
- Pass variables through the command line and variable files
- Work with variable validation

## Duration

Approximately 20 minutes

## Prerequisites

- Completed Lab 01
- Understanding of basic Terraform workflow

## Lab Steps

### Step 1: Create Lab Directory

```bash
mkdir lab-02-variables-outputs
cd lab-02-variables-outputs
```

### Step 2: Create Variables Configuration

Create `variables.tf`:

```hcl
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
```

### Step 3: Create Main Configuration

Create `main.tf`:

```hcl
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
```

### Step 4: Create Outputs Configuration

Create `outputs.tf`:

```hcl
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
```

### Step 5: Initialize Terraform

```bash
terraform init
```

### Step 6: Try to Apply (Will Fail)

```bash
terraform apply
```

This will fail because `student_name` has no default value and you didn't provide one.

### Step 7: Apply with Variable Value

Provide the variable via command line:

```bash
terraform apply -var="student_name=YourName"
```

Type `yes` to apply.

### Step 8: View Outputs

After applying, Terraform automatically displays outputs. You can also view them anytime:

```bash
terraform output
```

View a specific output:

```bash
terraform output file_path
```

### Step 9: Create a Variables File

Create `terraform.tfvars`:

```hcl
filename         = "custom.txt"
content          = "This content comes from terraform.tfvars file!"
file_permission  = "0600"
student_name     = "John Doe"
enable_backup    = true
```

### Step 10: Apply with Variable File

```bash
terraform apply
```

Terraform automatically loads `terraform.tfvars`. Type `yes` to apply.

Notice that now a backup file is also created because `enable_backup = true`.

### Step 11: Override Variables

You can override variables from files with command line:

```bash
terraform apply -var="content=Command line override!" -var="student_name=Jane"
```

### Step 12: Use Different Variable Files

Create `production.tfvars`:

```hcl
filename        = "production.txt"
content         = "Production environment configuration"
file_permission = "0400"
student_name    = "Production Admin"
enable_backup   = true
```

Apply with this specific file:

```bash
terraform apply -var-file="production.tfvars"
```

### Step 13: Explore Output Formats

Get output in JSON format:

```bash
terraform output -json
```

### Step 14: Clean Up

```bash
terraform destroy -var="student_name=YourName"
```

Or if using tfvars:

```bash
terraform destroy
```

## Key Concepts Learned

### 1. Variable Types

```hcl
variable "example_string" {
  type    = string
  default = "hello"
}

variable "example_number" {
  type    = number
  default = 42
}

variable "example_bool" {
  type    = bool
  default = true
}

variable "example_list" {
  type    = list(string)
  default = ["item1", "item2"]
}

variable "example_map" {
  type = map(string)
  default = {
    key1 = "value1"
    key2 = "value2"
  }
}
```

### 2. Variable Precedence (highest to lowest)

1. Command line flags (`-var` and `-var-file`)
2. `*.auto.tfvars` files (alphabetical order)
3. `terraform.tfvars` file
4. Environment variables (`TF_VAR_name`)
5. Default values in variable declarations

### 3. Output Values

Outputs are useful for:
- Displaying important information after apply
- Passing values to other Terraform configurations
- Extracting data for scripts or automation

### 4. Sensitive Variables

For sensitive data, mark variables as sensitive:

```hcl
variable "api_key" {
  type      = string
  sensitive = true
}

output "api_endpoint" {
  value     = "https://api.example.com"
  sensitive = false
}
```

## Challenge Exercise

Create a configuration that:
1. Takes variables for: `project_name`, `environment` (dev/staging/prod), `instance_count`
2. Creates multiple files (use `count` = `instance_count`)
3. Each file should be named: `${project_name}-${environment}-${count.index}.txt`
4. Output a list of all created file paths

<details>
<summary>Solution (click to expand)</summary>

`variables.tf`:
```hcl
variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
  
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "instance_count" {
  description = "Number of instances to create"
  type        = number
  default     = 3
  
  validation {
    condition     = var.instance_count > 0 && var.instance_count <= 10
    error_message = "Instance count must be between 1 and 10."
  }
}
```

`main.tf`:
```hcl
terraform {
  required_version = ">= 1.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

resource "local_file" "instances" {
  count    = var.instance_count
  filename = "${path.module}/${var.project_name}-${var.environment}-${count.index}.txt"
  content  = "Instance ${count.index} for ${var.project_name} in ${var.environment}"
}
```

`outputs.tf`:
```hcl
output "all_file_paths" {
  description = "List of all created file paths"
  value       = local_file.instances[*].filename
}

output "instance_count" {
  description = "Total number of instances created"
  value       = length(local_file.instances)
}
```

`terraform.tfvars`:
```hcl
project_name   = "myapp"
environment    = "dev"
instance_count = 5
```
</details>

## Advanced: Variable Validation

Add validation to your variables:

```hcl
variable "file_permission" {
  description = "Unix file permission"
  type        = string
  default     = "0644"
  
  validation {
    condition     = can(regex("^0[0-7]{3}$", var.file_permission))
    error_message = "File permission must be a valid octal (e.g., 0644)."
  }
}
```

## Troubleshooting

**Error: No value for required variable**
- Provide the variable via CLI, tfvars file, or environment variable

**Error: Invalid variable type**
- Check that the value matches the declared type

**Variables not loading from tfvars**
- Ensure filename is exactly `terraform.tfvars` or `*.auto.tfvars`
- Use `-var-file` flag for custom filenames

## Next Steps

Proceed to [Lab 03 - Multiple Resources](../lab-03-multiple-resources/README.md) to learn how to manage multiple resources and resource types!

## Additional Resources

- [Terraform Input Variables Documentation](https://www.terraform.io/docs/language/values/variables.html)
- [Terraform Output Values Documentation](https://www.terraform.io/docs/language/values/outputs.html)
