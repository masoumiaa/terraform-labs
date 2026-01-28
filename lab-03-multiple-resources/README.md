# Lab 03: Multiple Resources

## Objective

In this lab, you will:
- Create multiple resources in a single configuration
- Work with different resource types
- Understand resource addressing
- Use locals for computed values
- Learn about resource meta-arguments

## Duration

Approximately 25 minutes

## Prerequisites

- Completed Labs 01-02
- Understanding of variables and outputs

## Lab Steps

### Step 1: Create Lab Directory

```bash
mkdir lab-03-multiple-resources
cd lab-03-multiple-resources
```

### Step 2: Create Configuration with Multiple Resources

Create `main.tf`:

```hcl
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

# Local values for reusable expressions
locals {
  project_name = "terraform-lab-03"
  timestamp    = formatdate("YYYY-MM-DD-hhmm", timestamp())
  environment  = "development"
  
  common_tags = {
    Project     = local.project_name
    Environment = local.environment
    ManagedBy   = "Terraform"
  }
}

# Generate a random ID
resource "random_id" "server" {
  byte_length = 8
}

# Generate a random pet name
resource "random_pet" "server_name" {
  length    = 2
  separator = "-"
}

# Generate a random password
resource "random_password" "admin_password" {
  length  = 16
  special = true
}

# Create a configuration file
resource "local_file" "config" {
  filename = "${path.module}/config.json"
  content = jsonencode({
    server_id       = random_id.server.hex
    server_name     = random_pet.server_name.id
    environment     = local.environment
    project         = local.project_name
    created_at      = local.timestamp
    tags            = local.common_tags
  })
  file_permission = "0644"
}

# Create a README file
resource "local_file" "readme" {
  filename = "${path.module}/SERVER_README.md"
  content  = <<-EOF
    # Server Configuration
    
    ## Details
    - Server ID: ${random_id.server.hex}
    - Server Name: ${random_pet.server_name.id}
    - Environment: ${local.environment}
    - Project: ${local.project_name}
    - Created: ${local.timestamp}
    
    ## Configuration
    See config.json for full configuration details.
    
    ## Password
    The admin password is stored securely (not shown in this file).
  EOF
  file_permission = "0644"
}

# Create a secrets file (with sensitive data)
resource "local_sensitive_file" "secrets" {
  filename = "${path.module}/secrets.txt"
  content  = <<-EOF
    Admin Password: ${random_password.admin_password.result}
    Server ID: ${random_id.server.hex}
    Generated on: ${local.timestamp}
  EOF
  file_permission = "0600"
}

# Create multiple log files
resource "local_file" "logs" {
  count           = 3
  filename        = "${path.module}/log-${count.index}.txt"
  content         = "Log file ${count.index} for ${random_pet.server_name.id}"
  file_permission = "0644"
}
```

### Step 3: Create Outputs

Create `outputs.tf`:

```hcl
output "server_id" {
  description = "The generated server ID"
  value       = random_id.server.hex
}

output "server_name" {
  description = "The generated server name"
  value       = random_pet.server_name.id
}

output "admin_password" {
  description = "The admin password (sensitive)"
  value       = random_password.admin_password.result
  sensitive   = true
}

output "config_file_path" {
  description = "Path to the configuration file"
  value       = local_file.config.filename
}

output "all_log_files" {
  description = "List of all log files"
  value       = local_file.logs[*].filename
}

output "resource_count" {
  description = "Total number of resources created"
  value       = "Total: 8 resources (1 config, 1 readme, 1 secrets, 3 logs, 1 id, 1 password)"
}
```

### Step 4: Initialize and Apply

```bash
terraform init
terraform plan
terraform apply
```

Type `yes` to apply.

### Step 5: Examine Created Resources

Check the files created:

**Windows:**
```powershell
Get-ChildItem
Get-Content config.json
Get-Content SERVER_README.md
```

**Linux/Mac:**
```bash
ls -la
cat config.json
cat SERVER_README.md
```

### Step 6: View Sensitive Output

```bash
terraform output admin_password
```

This shows the sensitive value when explicitly requested.

### Step 7: Target Specific Resources

Destroy only the log files:

```bash
terraform destroy -target=local_file.logs
```

Type `yes` to confirm.

### Step 8: Recreate the Log Files

```bash
terraform apply
```

### Step 9: Use Terraform Show

View the current state with details:

```bash
terraform show
```

### Step 10: List All Resources

```bash
terraform state list
```

This shows all resources in your state.

### Step 11: Inspect a Specific Resource

```bash
terraform state show random_pet.server_name
```

### Step 12: Add More Resources

Add this to `main.tf` (at the end):

```hcl
# Create environment-specific files using for_each
resource "local_file" "env_configs" {
  for_each = {
    dev     = "Development configuration"
    staging = "Staging configuration"
    prod    = "Production configuration"
  }
  
  filename        = "${path.module}/config-${each.key}.txt"
  content         = each.value
  file_permission = "0644"
}
```

Apply the changes:

```bash
terraform plan
terraform apply
```

### Step 13: Clean Up

```bash
terraform destroy
```

## Key Concepts Learned

### 1. Locals

Locals allow you to define reusable values:

```hcl
locals {
  common_name = "${var.project}-${var.environment}"
  ports       = [80, 443, 8080]
  is_prod     = var.environment == "production"
}
```

Reference locals with `local.name` (singular).

### 2. Resource Meta-Arguments

- **count**: Create multiple similar resources
- **for_each**: Create resources from a map or set
- **depends_on**: Explicit dependencies
- **provider**: Select a specific provider instance
- **lifecycle**: Customize resource behavior

### 3. Resource Addressing

- Single resource: `resource_type.name`
- Counted resource: `resource_type.name[0]`
- For_each resource: `resource_type.name["key"]`
- All instances: `resource_type.name[*]` (splat expression)

### 4. Sensitive Data

Use `local_sensitive_file` for sensitive data and mark outputs as `sensitive = true`.

## Challenge Exercise

Create a configuration that:
1. Uses variables for `environment` (dev/staging/prod) and `replica_count`
2. Uses locals to determine configuration based on environment (e.g., different instance sizes)
3. Creates resources for each environment with different settings
4. Uses both `count` and `for_each` in different resources
5. Outputs a map of all created resources grouped by type

<details>
<summary>Solution (click to expand)</summary>

`variables.tf`:
```hcl
variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "replica_count" {
  description = "Number of replicas"
  type        = number
  default     = 2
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

locals {
  env_config = {
    dev = {
      instance_size = "small"
      backup        = false
    }
    staging = {
      instance_size = "medium"
      backup        = true
    }
    prod = {
      instance_size = "large"
      backup        = true
    }
  }
  
  current_config = local.env_config[var.environment]
}

# Create replica files using count
resource "local_file" "replicas" {
  count    = var.replica_count
  filename = "${path.module}/replica-${count.index}.txt"
  content  = <<-EOF
    Replica: ${count.index}
    Environment: ${var.environment}
    Instance Size: ${local.current_config.instance_size}
    Backup Enabled: ${local.current_config.backup}
  EOF
}

# Create service files using for_each
resource "local_file" "services" {
  for_each = toset(["web", "api", "database"])
  
  filename = "${path.module}/service-${each.key}.txt"
  content  = <<-EOF
    Service: ${each.key}
    Environment: ${var.environment}
    Config: ${local.current_config.instance_size}
  EOF
}
```

`outputs.tf`:
```hcl
output "resources_by_type" {
  value = {
    replicas = local_file.replicas[*].filename
    services = values(local_file.services)[*].filename
  }
}

output "environment_config" {
  value = local.current_config
}
```
</details>

## Advanced Topics

### Using `for_each` with Maps

```hcl
resource "local_file" "servers" {
  for_each = {
    web = {
      content = "Web Server"
      perm    = "0644"
    }
    db = {
      content = "Database Server"
      perm    = "0600"
    }
  }
  
  filename        = "${path.module}/${each.key}.txt"
  content         = each.value.content
  file_permission = each.value.perm
}
```

### Dynamic Content with Templates

```hcl
resource "local_file" "template" {
  filename = "${path.module}/output.txt"
  content  = templatefile("${path.module}/template.tpl", {
    name = "Server"
    env  = "Production"
  })
}
```

## Troubleshooting

**Error: count/for_each cannot be determined**
- Ensure count/for_each values are known at plan time
- Don't use computed values from resources

**Error: Duplicate resource**
- Each resource must have a unique type + name combination

**Can't reference resource attributes**
- Ensure resource exists and attribute is documented

## Next Steps

Proceed to [Lab 04 - Resource Dependencies](../lab-04-dependencies/README.md) to learn how Terraform manages dependencies between resources!

## Additional Resources

- [Terraform Resources Documentation](https://www.terraform.io/docs/language/resources/index.html)
- [Meta-Arguments Documentation](https://www.terraform.io/docs/language/meta-arguments/count.html)
- [Random Provider Documentation](https://registry.terraform.io/providers/hashicorp/random/latest/docs)
