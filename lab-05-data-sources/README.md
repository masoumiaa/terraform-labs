# Lab 05: Data Sources

## Objective

In this lab, you will:
- Understand what data sources are and when to use them
- Query existing resources with data sources
- Use data sources to reference external information
- Combine data sources with resources
- Filter and transform data source results

## Duration

Approximately 30 minutes

## Prerequisites

- Completed Labs 01-04
- Understanding of resources and dependencies

## Lab Steps

### Step 1: Create Lab Directory

```bash
mkdir lab-05-data-sources
cd lab-05-data-sources
```

### Step 2: Understanding Data Sources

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

# First, create a file resource
resource "local_file" "source" {
  filename = "${path.module}/source.txt"
  content  = <<-EOF
    This is source data.
    Created: ${timestamp()}
    Environment: Development
  EOF
  file_permission = "0644"
}

# Now use a data source to read it
data "local_file" "read_source" {
  filename = local_file.source.filename
  
  depends_on = [local_file.source]
}

# Create another file using the data source content
resource "local_file" "processed" {
  filename = "${path.module}/processed.txt"
  content  = <<-EOF
    Processed Data
    ==============
    Original file: ${data.local_file.read_source.filename}
    Original content length: ${length(data.local_file.read_source.content)} bytes
    
    Original Content:
    ${data.local_file.read_source.content}
  EOF
  file_permission = "0644"
}
```

### Step 3: Initialize and Apply

```bash
terraform init
terraform plan
terraform apply
```

### Step 4: Verify the Data Source

Check both files:

**Windows:**
```powershell
Get-Content source.txt
Get-Content processed.txt
```

**Linux/Mac:**
```bash
cat source.txt
cat processed.txt
```

### Step 5: Using Multiple Data Sources

Add to `main.tf`:

```hcl
# Create multiple source files
resource "local_file" "configs" {
  for_each = {
    dev     = "Development configuration"
    staging = "Staging configuration"
    prod    = "Production configuration"
  }
  
  filename        = "${path.module}/config-${each.key}.txt"
  content         = "${each.value}\nEnvironment: ${each.key}"
  file_permission = "0644"
}

# Read all config files using data sources
data "local_file" "all_configs" {
  for_each = local_file.configs
  filename = each.value.filename
}

# Create a summary file
resource "local_file" "summary" {
  filename = "${path.module}/summary.txt"
  content  = <<-EOF
    Configuration Summary
    ====================
    
    %{for key, config in data.local_file.all_configs~}
    ${key}: ${config.filename}
      Content: ${config.content}
    
    %{endfor~}
    Total configs: ${length(data.local_file.all_configs)}
  EOF
  file_permission = "0644"
}
```

### Step 6: Apply Changes

```bash
terraform apply
```

### Step 7: Working with External Data

Create `external-data.json`:

```json
{
  "project": "terraform-lab",
  "version": "1.0.0",
  "environment": "development"
}
```

Update `main.tf` to add:

```hcl
# Read external JSON file
data "local_file" "external_config" {
  filename = "${path.module}/external-data.json"
}

# Parse and use the JSON data
locals {
  external_data = jsondecode(data.local_file.external_config.content)
}

# Create a file using external data
resource "local_file" "from_external" {
  filename = "${path.module}/external-processed.txt"
  content  = <<-EOF
    Configuration from External File
    =================================
    Project: ${local.external_data.project}
    Version: ${local.external_data.version}
    Environment: ${local.external_data.environment}
    
    Source: ${data.local_file.external_config.filename}
  EOF
  file_permission = "0644"
}
```

### Step 8: Create the JSON File and Apply

Create the JSON file first:

**Windows:**
```powershell
@"
{
  "project": "terraform-lab",
  "version": "1.0.0",
  "environment": "development"
}
"@ | Out-File -Encoding utf8 external-data.json
```

**Linux/Mac:**
```bash
cat > external-data.json <<EOF
{
  "project": "terraform-lab",
  "version": "1.0.0",
  "environment": "development"
}
EOF
```

Then apply:

```bash
terraform apply
```

### Step 9: Using Data Source Outputs

Create `outputs.tf`:

```hcl
output "source_file_content" {
  description = "Content read from data source"
  value       = data.local_file.read_source.content
}

output "all_config_files" {
  description = "All configuration files read"
  value       = { for k, v in data.local_file.all_configs : k => v.filename }
}

output "external_config" {
  description = "Parsed external configuration"
  value       = local.external_data
}

output "content_checksums" {
  description = "MD5 checksums of all data source files"
  value = {
    source  = data.local_file.read_source.content_md5
    configs = { for k, v in data.local_file.all_configs : k => v.content_md5 }
  }
}
```

### Step 10: View Outputs

```bash
terraform output
terraform output -json
```

### Step 11: Conditional Data Sources

Create `conditional.tf`:

```hcl
variable "read_existing" {
  description = "Whether to read an existing config file"
  type        = bool
  default     = true
}

variable "existing_file" {
  description = "Path to existing file to read"
  type        = string
  default     = "external-data.json"
}

# Conditionally read a file
data "local_file" "conditional_read" {
  count    = var.read_existing ? 1 : 0
  filename = "${path.module}/${var.existing_file}"
}

# Use the conditional data
resource "local_file" "conditional_output" {
  filename = "${path.module}/conditional.txt"
  content  = var.read_existing ? "Read content from: ${data.local_file.conditional_read[0].filename}" : "No file read"
}
```

### Step 12: Apply with Conditional Logic

```bash
terraform apply -var="read_existing=true"
```

Try with false:

```bash
terraform apply -var="read_existing=false"
```

### Step 13: Advanced - Template Data Source

Create a template file `template.tpl`:

```
Application: ${app_name}
Version: ${app_version}
Environment: ${environment}
Port: ${port}
```

Update `main.tf`:

```hcl
# Read template file
data "local_file" "template" {
  filename = "${path.module}/template.tpl"
}

# Create multiple files from template
locals {
  environments = {
    dev = {
      app_name    = "myapp"
      app_version = "1.0.0"
      environment = "development"
      port        = 3000
    }
    prod = {
      app_name    = "myapp"
      app_version = "1.0.0"
      environment = "production"
      port        = 80
    }
  }
}

resource "local_file" "from_template" {
  for_each = local.environments
  
  filename = "${path.module}/app-${each.key}.conf"
  content = templatefile("${path.module}/template.tpl", each.value)
}
```

### Step 14: Create Template and Apply

**Windows:**
```powershell
@"
Application: `${app_name}
Version: `${app_version}
Environment: `${environment}
Port: `${port}
"@ | Out-File -Encoding utf8 template.tpl
```

**Linux/Mac:**
```bash
cat > template.tpl <<'EOF'
Application: ${app_name}
Version: ${app_version}
Environment: ${environment}
Port: ${port}
EOF
```

Apply:

```bash
terraform apply
```

### Step 15: Clean Up

```bash
terraform destroy
```

## Key Concepts Learned

### 1. Data Sources vs Resources

**Resources:**
- Create, update, or delete infrastructure
- Managed by Terraform
- Can be destroyed

**Data Sources:**
- Read-only
- Query existing information
- Not managed by Terraform
- Cannot be destroyed

### 2. Data Source Syntax

```hcl
data "PROVIDER_TYPE" "NAME" {
  # query parameters
  argument1 = value1
}

# Reference: data.PROVIDER_TYPE.NAME.attribute
```

### 3. Common Use Cases

- Reading configuration files
- Querying cloud resources not managed by Terraform
- Fetching dynamic values (AMI IDs, availability zones)
- Reading outputs from other Terraform workspaces
- Integrating with external systems

### 4. Data Source Attributes

All data sources provide:
- `id` - Unique identifier
- Provider-specific attributes

Example for `local_file`:
- `content` - File content as string
- `content_base64` - Base64 encoded content
- `content_md5` - MD5 hash
- `filename` - Path to file

## Challenge Exercise

Create a configuration that:

1. Creates multiple JSON files with different configurations
2. Uses data sources to read all JSON files
3. Parses the JSON content
4. Creates a merged configuration file combining all data
5. Outputs statistics about the combined data

<details>
<summary>Solution (click to expand)</summary>

```hcl
terraform {
  required_version = ">= 1.0"
  required_providers {
    local = { source = "hashicorp/local", version = "~> 2.0" }
  }
}

# Create source JSON files
locals {
  services = {
    web = {
      name = "web-service"
      port = 80
      replicas = 3
    }
    api = {
      name = "api-service"
      port = 8080
      replicas = 2
    }
    db = {
      name = "db-service"
      port = 5432
      replicas = 1
    }
  }
}

resource "local_file" "service_configs" {
  for_each = local.services
  filename = "${path.module}/service-${each.key}.json"
  content  = jsonencode(each.value)
}

# Read all service configs
data "local_file" "read_configs" {
  for_each   = local_file.service_configs
  filename   = each.value.filename
  depends_on = [local_file.service_configs]
}

# Parse and merge
locals {
  parsed_configs = {
    for k, v in data.local_file.read_configs :
    k => jsondecode(v.content)
  }
  
  total_replicas = sum([
    for k, v in local.parsed_configs : v.replicas
  ])
  
  all_ports = [
    for k, v in local.parsed_configs : v.port
  ]
}

# Create merged configuration
resource "local_file" "merged" {
  filename = "${path.module}/merged-config.json"
  content = jsonencode({
    services       = local.parsed_configs
    total_replicas = local.total_replicas
    all_ports      = local.all_ports
    service_count  = length(local.parsed_configs)
  })
}

# Outputs
output "statistics" {
  value = {
    total_services = length(local.parsed_configs)
    total_replicas = local.total_replicas
    ports_used     = local.all_ports
  }
}
```
</details>

## Advanced Topics

### 1. Data Source Dependencies

Data sources are read during the plan phase, so they must be available before `terraform plan`:

```hcl
resource "local_file" "create_first" {
  filename = "${path.module}/required.txt"
  content  = "Required content"
}

data "local_file" "read_it" {
  filename   = local_file.create_first.filename
  depends_on = [local_file.create_first]
}
```

### 2. Filtering Data Sources

Some providers support filtering:

```hcl
# Example pattern (not local provider)
data "aws_ami" "ubuntu" {
  most_recent = true
  
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-*"]
  }
}
```

## Troubleshooting

**Error: File does not exist**
- Ensure the file is created before the data source tries to read it
- Use `depends_on` if needed

**Error: Invalid data source attribute**
- Check provider documentation for available attributes

**Data source not updating**
- Data sources refresh on every `terraform plan`
- Check if the source data has actually changed

## Next Steps

Proceed to [Lab 06 - Terraform State](../lab-06-state/README.md) to learn about state management!

## Additional Resources

- [Terraform Data Sources Documentation](https://www.terraform.io/docs/language/data-sources/index.html)
- [Local Provider Data Sources](https://registry.terraform.io/providers/hashicorp/local/latest/docs/data-sources/file)
