# Lab 07: Introduction to Modules

## Objective

In this lab, you will:
- Understand what Terraform modules are
- Create your first module
- Use input variables and outputs in modules
- Call modules from root configurations
- Work with module sources
- Learn module best practices

## Duration

Approximately 35 minutes

## Prerequisites

- Completed Labs 01-06
- Understanding of variables, outputs, and resources

## Lab Steps

### Step 1: Create Lab Directory Structure

```bash
mkdir -p lab-07-modules
cd lab-07-modules
mkdir -p modules/file-creator
```

### Step 2: Create Your First Module

Create `modules/file-creator/main.tf`:

```hcl
# Module: file-creator
# Purpose: Creates a configurable text file

terraform {
  required_version = ">= 1.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

resource "local_file" "this" {
  filename        = "${var.output_directory}/${var.filename}"
  content         = var.content
  file_permission = var.file_permission
}
```

Create `modules/file-creator/variables.tf`:

```hcl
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
```

Create `modules/file-creator/outputs.tf`:

```hcl
output "file_path" {
  description = "Full path of the created file"
  value       = local_file.this.filename
}

output "file_id" {
  description = "ID of the file resource"
  value       = local_file.this.id
}

output "content_md5" {
  description = "MD5 hash of file content"
  value       = local_file.this.content_md5
}
```

Create `modules/file-creator/README.md`:

```markdown
# File Creator Module

Creates a local file with configurable content and permissions.

## Usage

```hcl
module "example" {
  source = "./modules/file-creator"
  
  filename          = "example.txt"
  content           = "Hello from module!"
  output_directory  = "./output"
  file_permission   = "0644"
}
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| filename | Name of the file | string | - | yes |
| content | File content | string | - | yes |
| output_directory | Output directory | string | "." | no |
| file_permission | File permission | string | "0644" | no |

## Outputs

| Name | Description |
|------|-------------|
| file_path | Full path to created file |
| file_id | Resource ID |
| content_md5 | MD5 hash of content |
```

### Step 3: Use the Module

Create `main.tf` in the root directory:

```hcl
terraform {
  required_version = ">= 1.0"
}

# Use the module once
module "welcome_file" {
  source = "./modules/file-creator"
  
  filename         = "welcome.txt"
  content          = "Welcome to Terraform Modules!"
  output_directory = path.module
}

# Use the module multiple times
module "config_files" {
  source   = "./modules/file-creator"
  for_each = {
    dev     = "Development environment configuration"
    staging = "Staging environment configuration"
    prod    = "Production environment configuration"
  }
  
  filename         = "config-${each.key}.txt"
  content          = each.value
  output_directory = path.module
  file_permission  = each.key == "prod" ? "0600" : "0644"
}
```

### Step 4: Initialize and Apply

```bash
terraform init
terraform plan
terraform apply
```

Notice that Terraform downloads and initializes the module.

### Step 5: Create Outputs for Module Results

Create `outputs.tf`:

```hcl
output "welcome_file_path" {
  description = "Path to the welcome file"
  value       = module.welcome_file.file_path
}

output "all_config_files" {
  description = "All configuration files created"
  value = {
    for k, v in module.config_files : k => v.file_path
  }
}

output "file_checksums" {
  description = "MD5 checksums of all files"
  value = {
    welcome = module.welcome_file.content_md5
    configs = { for k, v in module.config_files : k => v.content_md5 }
  }
}
```

Apply to see outputs:

```bash
terraform apply
terraform output
```

### Step 6: Create a More Complex Module

Create `modules/server-config/main.tf`:

```hcl
terraform {
  required_providers {
    local  = { source = "hashicorp/local", version = "~> 2.0" }
    random = { source = "hashicorp/random", version = "~> 3.0" }
  }
}

# Generate server ID
resource "random_id" "server" {
  byte_length = 4
}

# Generate password if needed
resource "random_password" "admin" {
  count   = var.create_password ? 1 : 0
  length  = 16
  special = true
}

# Create main config file
resource "local_file" "config" {
  filename = "${var.output_directory}/${var.server_name}-config.json"
  content = jsonencode({
    server_name = var.server_name
    server_id   = random_id.server.hex
    environment = var.environment
    port        = var.port
    replicas    = var.replicas
    tags        = var.tags
    has_password = var.create_password
  })
  file_permission = "0644"
}

# Create password file if password was generated
resource "local_sensitive_file" "password" {
  count           = var.create_password ? 1 : 0
  filename        = "${var.output_directory}/${var.server_name}-password.txt"
  content         = "Admin Password: ${random_password.admin[0].result}"
  file_permission = "0600"
}

# Create README
resource "local_file" "readme" {
  filename = "${var.output_directory}/${var.server_name}-README.md"
  content  = <<-EOF
    # ${var.server_name}
    
    ## Configuration
    - Server ID: ${random_id.server.hex}
    - Environment: ${var.environment}
    - Port: ${var.port}
    - Replicas: ${var.replicas}
    
    ## Files
    - Configuration: ${var.server_name}-config.json
    ${var.create_password ? "- Password: ${var.server_name}-password.txt" : ""}
    
    ## Tags
    ${join("\n", [for k, v in var.tags : "- ${k}: ${v}"])}
  EOF
  file_permission = "0644"
}
```

Create `modules/server-config/variables.tf`:

```hcl
variable "server_name" {
  description = "Name of the server"
  type        = string
  
  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.server_name))
    error_message = "Server name must contain only lowercase letters, numbers, and hyphens."
  }
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "development"
  
  validation {
    condition     = contains(["development", "staging", "production"], var.environment)
    error_message = "Environment must be development, staging, or production."
  }
}

variable "port" {
  description = "Server port"
  type        = number
  default     = 8080
}

variable "replicas" {
  description = "Number of replicas"
  type        = number
  default     = 1
}

variable "tags" {
  description = "Tags to apply"
  type        = map(string)
  default     = {}
}

variable "create_password" {
  description = "Whether to create an admin password"
  type        = bool
  default     = false
}

variable "output_directory" {
  description = "Output directory for files"
  type        = string
  default     = "."
}
```

Create `modules/server-config/outputs.tf`:

```hcl
output "server_id" {
  description = "Generated server ID"
  value       = random_id.server.hex
}

output "config_file" {
  description = "Path to config file"
  value       = local_file.config.filename
}

output "readme_file" {
  description = "Path to README file"
  value       = local_file.readme.filename
}

output "admin_password" {
  description = "Admin password (sensitive)"
  value       = var.create_password ? random_password.admin[0].result : null
  sensitive   = true
}

output "server_info" {
  description = "Complete server information"
  value = {
    name        = var.server_name
    id          = random_id.server.hex
    environment = var.environment
    port        = var.port
    replicas    = var.replicas
  }
}
```

### Step 7: Use the Complex Module

Update `main.tf`:

```hcl
terraform {
  required_version = ">= 1.0"
}

# Create development server
module "dev_server" {
  source = "./modules/server-config"
  
  server_name      = "webapp-dev"
  environment      = "development"
  port             = 3000
  replicas         = 1
  create_password  = true
  output_directory = "${path.module}/output"
  
  tags = {
    Team    = "Development"
    Project = "WebApp"
  }
}

# Create production servers
module "prod_servers" {
  source   = "./modules/server-config"
  for_each = toset(["api", "web", "worker"])
  
  server_name      = "${each.key}-prod"
  environment      = "production"
  port             = each.key == "web" ? 80 : 8080
  replicas         = each.key == "worker" ? 3 : 2
  create_password  = true
  output_directory = "${path.module}/output"
  
  tags = {
    Team        = "Operations"
    Project     = "WebApp"
    ServerType  = each.key
  }
}
```

### Step 8: Create Output Directory and Apply

```bash
mkdir output
terraform init
terraform apply
```

### Step 9: View Module Outputs

Update `outputs.tf`:

```hcl
output "dev_server_info" {
  description = "Development server information"
  value       = module.dev_server.server_info
}

output "prod_servers_info" {
  description = "Production servers information"
  value = {
    for k, v in module.prod_servers : k => v.server_info
  }
}

output "all_config_files" {
  description = "All configuration files"
  value = concat(
    [module.dev_server.config_file],
    [for k, v in module.prod_servers : v.config_file]
  )
}
```

View outputs:

```bash
terraform output
terraform output -json
```

### Step 10: Module Versioning

Create `.gitignore`:

```
# Local .terraform directories
**/.terraform/*

# .tfstate files
*.tfstate
*.tfstate.*

# Crash log files
crash.log

# Ignore override files
override.tf
override.tf.json
*_override.tf
*_override.tf.json

# Ignore CLI configuration files
.terraformrc
terraform.rc

# Ignore sensitive files
*-password.txt
secrets.txt
```

### Step 11: Module Documentation

Create `modules/server-config/README.md`:

```markdown
# Server Configuration Module

Creates server configuration files with optional password generation.

## Features

- Generates unique server IDs
- Creates JSON configuration files
- Optional password generation
- Automatic README creation
- Configurable environments

## Usage

```hcl
module "server" {
  source = "./modules/server-config"
  
  server_name     = "my-server"
  environment     = "production"
  port            = 8080
  replicas        = 3
  create_password = true
  
  tags = {
    Team = "DevOps"
  }
}
```

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.0 |
| local | ~> 2.0 |
| random | ~> 3.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| server_name | Server name | string | - | yes |
| environment | Environment | string | "development" | no |
| port | Server port | number | 8080 | no |
| replicas | Number of replicas | number | 1 | no |
| tags | Resource tags | map(string) | {} | no |
| create_password | Create admin password | bool | false | no |
| output_directory | Output directory | string | "." | no |

## Outputs

| Name | Description |
|------|-------------|
| server_id | Generated server ID |
| config_file | Configuration file path |
| readme_file | README file path |
| admin_password | Admin password (sensitive) |
| server_info | Complete server information |

## Examples

See the root `main.tf` for usage examples.
```

### Step 12: Test Module Variations

Create `test.tf`:

```hcl
# Test minimal configuration
module "test_minimal" {
  source = "./modules/server-config"
  
  server_name      = "test-minimal"
  output_directory = "${path.module}/output"
}

# Test with all options
module "test_full" {
  source = "./modules/server-config"
  
  server_name      = "test-full"
  environment      = "staging"
  port             = 9000
  replicas         = 5
  create_password  = true
  output_directory = "${path.module}/output"
  
  tags = {
    Test        = "true"
    Environment = "staging"
    Owner       = "terraform-lab"
  }
}
```

Apply:

```bash
terraform apply
```

### Step 13: View All Created Files

**Windows:**
```powershell
Get-ChildItem -Recurse output
```

**Linux/Mac:**
```bash
find output -type f
```

### Step 14: Clean Up

```bash
terraform destroy
```

## Key Concepts Learned

### 1. What are Modules?

Modules are containers for multiple resources that are used together. They:
- Organize code
- Enable reuse
- Simplify management
- Enforce standards

### 2. Module Structure

```
module/
├── main.tf          # Main resources
├── variables.tf     # Input variables
├── outputs.tf       # Output values
├── README.md        # Documentation
└── versions.tf      # Provider requirements (optional)
```

### 3. Calling Modules

```hcl
module "example" {
  source = "./path/to/module"  # Required
  
  # Input variables
  variable1 = value1
  variable2 = value2
}
```

### 4. Module Sources

- Local paths: `./modules/mymodule`
- Terraform Registry: `terraform-aws-modules/vpc/aws`
- GitHub: `github.com/user/repo//modules/example`
- Git: `git::https://example.com/repo.git//modules/example`
- HTTP: `https://example.com/module.zip`

### 5. Accessing Module Outputs

```hcl
module.module_name.output_name
```

## Challenge Exercise

Create a complete application stack using modules:

1. Create a "network" module (creates network config files)
2. Create a "database" module (creates DB config files)
3. Create an "application" module (creates app config files)
4. Use all three modules in the root configuration
5. Pass outputs from one module as inputs to another
6. Create comprehensive outputs showing the entire stack

<details>
<summary>Hint</summary>

Structure:
```
modules/
  ├── network/
  ├── database/
  └── application/
main.tf
outputs.tf
```

Pass data between modules:
```hcl
module "database" {
  source     = "./modules/database"
  network_id = module.network.network_id
}

module "application" {
  source    = "./modules/application"
  db_config = module.database.connection_string
}
```
</details>

## Best Practices

✅ **DO:**
- Keep modules focused and single-purpose
- Document all variables and outputs
- Use semantic versioning for published modules
- Include examples in documentation
- Validate inputs with validation rules
- Use consistent naming conventions

❌ **DON'T:**
- Make modules too complex
- Hard-code values that should be variables
- Create circular dependencies between modules
- Expose unnecessary outputs
- Skip input validation

## Troubleshooting

**Error: Module not found**
- Check the source path
- Run `terraform init` after adding modules

**Error: Required variable not set**
- Ensure all required variables are provided when calling the module

**Error: Cannot access module output**
- Ensure the output is defined in the module's `outputs.tf`
- Check the output name spelling

## Next Steps

Proceed to [Lab 08 - Count and For_Each](../lab-08-count-foreach/README.md) to master advanced resource iteration!

## Additional Resources

- [Terraform Modules Documentation](https://www.terraform.io/docs/language/modules/index.html)
- [Terraform Registry](https://registry.terraform.io/)
- [Module Development Best Practices](https://www.terraform.io/docs/language/modules/develop/index.html)
