# Lab 08: Count and For_Each

## Objective

In this lab, you will:
- Master the `count` meta-argument
- Learn when and how to use `for_each`
- Understand the differences between count and for_each
- Work with sets, maps, and lists
- Learn best practices for resource iteration

## Duration

Approximately 30 minutes

## Prerequisites

- Completed Labs 01-07
- Understanding of variables and data types

## Lab Steps

### Step 1: Create Lab Directory

```bash
mkdir lab-08-count-foreach
cd lab-08-count-foreach
```

### Step 2: Understanding Count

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

variable "instance_count" {
  description = "Number of instances to create"
  type        = number
  default     = 3
}

# Using count with a number
resource "random_id" "servers" {
  count       = var.instance_count
  byte_length = 4
}

# Reference count resources
resource "local_file" "server_configs" {
  count    = var.instance_count
  filename = "${path.module}/server-${count.index}.txt"
  content  = <<-EOF
    Server Configuration ${count.index}
    ===================================
    Server ID: ${random_id.servers[count.index].hex}
    Index: ${count.index}
    Total Servers: ${var.instance_count}
  EOF
  file_permission = "0644"
}
```

### Step 3: Initialize and Apply

```bash
terraform init
terraform apply
```

### Step 4: Understanding Count Index

Add to `main.tf`:

```hcl
# Using count with conditional creation
variable "create_backup" {
  description = "Whether to create backup files"
  type        = bool
  default     = true
}

resource "local_file" "backups" {
  count    = var.create_backup ? var.instance_count : 0
  filename = "${path.module}/backup-${count.index}.txt"
  content  = "Backup for server ${count.index}: ${random_id.servers[count.index].hex}"
}
```

Apply:

```bash
terraform apply
```

### Step 5: Count Limitations

Try to change the count:

```bash
terraform apply -var="instance_count=5"
```

Now reduce it:

```bash
terraform apply -var="instance_count=2"
```

Notice that Terraform destroys the last instances (indexes 2, 3, 4).

### Step 6: Introduction to for_each with Sets

Create `foreach.tf`:

```hcl
# Using for_each with a set
variable "environments" {
  description = "Set of environments"
  type        = set(string)
  default     = ["dev", "staging", "prod"]
}

resource "local_file" "env_configs" {
  for_each = var.environments
  
  filename = "${path.module}/env-${each.key}.txt"
  content  = <<-EOF
    Environment: ${each.key}
    Configuration for ${each.key} environment
  EOF
  file_permission = "0644"
}
```

Apply:

```bash
terraform apply
```

### Step 7: for_each with Maps

Add to `foreach.tf`:

```hcl
# Using for_each with a map
variable "servers" {
  description = "Map of server configurations"
  type = map(object({
    port     = number
    replicas = number
  }))
  default = {
    web = {
      port     = 80
      replicas = 3
    }
    api = {
      port     = 8080
      replicas = 2
    }
    database = {
      port     = 5432
      replicas = 1
    }
  }
}

resource "random_id" "server_ids" {
  for_each    = var.servers
  byte_length = 4
}

resource "local_file" "server_manifests" {
  for_each = var.servers
  
  filename = "${path.module}/manifest-${each.key}.yaml"
  content  = <<-EOF
    name: ${each.key}
    id: ${random_id.server_ids[each.key].hex}
    port: ${each.value.port}
    replicas: ${each.value.replicas}
    type: ${each.key}
  EOF
  file_permission = "0644"
}
```

Apply:

```bash
terraform apply
```

### Step 8: Converting Lists to Sets

Add to `foreach.tf`:

```hcl
# Convert list to set for for_each
variable "service_names" {
  description = "List of service names"
  type        = list(string)
  default     = ["frontend", "backend", "cache", "queue"]
}

resource "local_file" "services" {
  for_each = toset(var.service_names)
  
  filename = "${path.module}/service-${each.key}.conf"
  content  = "Service: ${each.key}\nStatus: active"
  file_permission = "0644"
}
```

Apply:

```bash
terraform apply
```

### Step 9: Dynamic for_each Values

Create `dynamic.tf`:

```hcl
# Use locals to create dynamic for_each maps
locals {
  # Create a map from multiple sources
  all_services = {
    for idx, name in var.service_names :
    name => {
      index = idx
      port  = 8000 + idx
    }
  }
  
  # Filter based on conditions
  prod_servers = {
    for k, v in var.servers :
    k => v
    if v.replicas > 1
  }
}

resource "local_file" "service_details" {
  for_each = local.all_services
  
  filename = "${path.module}/detail-${each.key}.txt"
  content  = <<-EOF
    Service: ${each.key}
    Index: ${each.value.index}
    Port: ${each.value.port}
  EOF
}

resource "local_file" "prod_only" {
  for_each = local.prod_servers
  
  filename = "${path.module}/prod-${each.key}.json"
  content = jsonencode({
    name     = each.key
    port     = each.value.port
    replicas = each.value.replicas
    ha       = each.value.replicas > 1
  })
}
```

Apply:

```bash
terraform apply
```

### Step 10: Splat Expressions

Create `outputs.tf`:

```hcl
# Outputs using count and for_each

# Count resources - use splat or index
output "server_ids_list" {
  description = "All server IDs from count"
  value       = random_id.servers[*].hex
}

output "server_files_list" {
  description = "All server config files from count"
  value       = local_file.server_configs[*].filename
}

# for_each resources - use for expression
output "env_configs_map" {
  description = "All environment configs from for_each"
  value = {
    for k, v in local_file.env_configs : k => v.filename
  }
}

output "server_manifests_map" {
  description = "All server manifests from for_each"
  value = {
    for k, v in local_file.server_manifests :
    k => {
      filename = v.filename
      id       = random_id.server_ids[k].hex
      port     = var.servers[k].port
    }
  }
}

# Combined output
output "all_services" {
  description = "All services with details"
  value = {
    count_based = {
      total = var.instance_count
      ids   = random_id.servers[*].hex
    }
    foreach_based = {
      environments = keys(local_file.env_configs)
      servers      = keys(local_file.server_manifests)
      services     = keys(local_file.services)
    }
  }
}
```

View outputs:

```bash
terraform apply
terraform output
```

### Step 11: Nested Iteration

Create `nested.tf`:

```hcl
# Complex nested iteration
locals {
  # Create combinations of environments and services
  env_service_combinations = flatten([
    for env in ["dev", "prod"] : [
      for service in ["web", "api"] : {
        key     = "${env}-${service}"
        env     = env
        service = service
        port    = service == "web" ? 80 : 8080
      }
    ]
  ])
  
  # Convert to map for for_each
  env_service_map = {
    for combo in local.env_service_combinations :
    combo.key => combo
  }
}

resource "local_file" "combinations" {
  for_each = local.env_service_map
  
  filename = "${path.module}/combo-${each.key}.txt"
  content  = <<-EOF
    Combination: ${each.key}
    Environment: ${each.value.env}
    Service: ${each.value.service}
    Port: ${each.value.port}
  EOF
}
```

Apply:

```bash
terraform apply
```

### Step 12: Conditional for_each

Add to `dynamic.tf`:

```hcl
variable "enable_monitoring" {
  description = "Enable monitoring configs"
  type        = bool
  default     = true
}

resource "local_file" "monitoring" {
  for_each = var.enable_monitoring ? var.servers : {}
  
  filename = "${path.module}/monitoring-${each.key}.txt"
  content  = "Monitoring enabled for ${each.key} on port ${each.value.port}"
}
```

Test with both true and false:

```bash
terraform apply -var="enable_monitoring=true"
terraform apply -var="enable_monitoring=false"
```

### Step 13: Referencing for_each Resources

Create `references.tf`:

```hcl
# Reference for_each resources in other resources
resource "local_file" "summary" {
  filename = "${path.module}/SUMMARY.txt"
  content  = <<-EOF
    Resource Summary
    ================
    
    Count-based Resources:
    ${join("\n", [for i, id in random_id.servers : "  - Server ${i}: ${id.hex}"])}
    
    For_each Environments:
    ${join("\n", [for k, v in local_file.env_configs : "  - ${k}: ${v.filename}"])}
    
    For_each Servers:
    ${join("\n", [for k, v in local_file.server_manifests : "  - ${k}: Port ${var.servers[k].port}"])}
    
    For_each Services:
    ${join("\n", [for k, v in local_file.services : "  - ${k}"])}
  EOF
}
```

Apply:

```bash
terraform apply
```

### Step 14: Clean Up

```bash
terraform destroy
```

## Key Concepts Learned

### 1. Count vs For_Each

**Count:**
- ✅ Simple numbered iteration
- ✅ When order doesn't matter
- ❌ Resources referenced by index
- ❌ Inserting/removing items causes recreation

**For_Each:**
- ✅ Works with maps and sets
- ✅ Resources referenced by key
- ✅ Adding/removing items is safe
- ✅ Better for maintainability

### 2. When to Use Count

```hcl
# Good use cases:
resource "local_file" "simple" {
  count = 5  # Just need N identical resources
}

resource "local_file" "conditional" {
  count = var.enabled ? 1 : 0  # Conditional creation
}
```

### 3. When to Use For_Each

```hcl
# Good use cases:
resource "local_file" "named" {
  for_each = toset(["alpha", "beta", "gamma"])  # Named resources
}

resource "local_file" "configured" {
  for_each = var.config_map  # Different configuration per resource
}
```

### 4. Referencing Resources

```hcl
# Count - use index or splat
resource.name[0]      # Single resource
resource.name[*]      # All resources (splat)

# For_each - use key
resource.name["key"]  # Single resource
values(resource.name) # All resources
```

## Challenge Exercise

Create a configuration that:

1. Defines a complex map of applications with properties (name, port, replicas, environment)
2. Uses `for_each` to create config files for each application
3. Uses `count` to create multiple log files per application (based on replicas)
4. Creates a summary file showing all applications and their resources
5. Uses nested iteration to create environment-specific files

<details>
<summary>Solution (click to expand)</summary>

```hcl
terraform {
  required_version = ">= 1.0"
  required_providers {
    local = { source = "hashicorp/local", version = "~> 2.0" }
  }
}

variable "applications" {
  type = map(object({
    port        = number
    replicas    = number
    environment = string
  }))
  default = {
    webapp = {
      port        = 80
      replicas    = 3
      environment = "prod"
    }
    api = {
      port        = 8080
      replicas    = 2
      environment = "prod"
    }
    worker = {
      port        = 0
      replicas    = 5
      environment = "prod"
    }
  }
}

# Application configs using for_each
resource "local_file" "app_configs" {
  for_each = var.applications
  
  filename = "${path.module}/app-${each.key}.conf"
  content  = <<-EOF
    [${each.key}]
    port = ${each.value.port}
    replicas = ${each.value.replicas}
    environment = ${each.value.environment}
  EOF
}

# Flatten for nested iteration
locals {
  app_log_files = flatten([
    for app_name, app_config in var.applications : [
      for i in range(app_config.replicas) : {
        key      = "${app_name}-${i}"
        app_name = app_name
        replica  = i
        env      = app_config.environment
      }
    ]
  ])
  
  app_log_map = {
    for item in local.app_log_files : item.key => item
  }
}

# Log files using for_each on flattened list
resource "local_file" "app_logs" {
  for_each = local.app_log_map
  
  filename = "${path.module}/logs/${each.value.app_name}-replica-${each.value.replica}.log"
  content  = "Log file for ${each.value.app_name} replica ${each.value.replica} in ${each.value.env}"
}

# Summary
resource "local_file" "summary" {
  filename = "${path.module}/DEPLOYMENT_SUMMARY.txt"
  content  = <<-EOF
    Deployment Summary
    ==================
    
    Applications:
    ${join("\n", [for k, v in var.applications : "  ${k}: ${v.replicas} replicas on port ${v.port}"])}
    
    Total replicas: ${sum([for v in var.applications : v.replicas])}
    Total log files: ${length(local_file.app_logs)}
  EOF
}

output "deployment_info" {
  value = {
    applications = keys(var.applications)
    total_replicas = sum([for v in var.applications : v.replicas])
    configs = [for k, v in local_file.app_configs : v.filename]
    log_files = length(local_file.app_logs)
  }
}
```
</details>

## Best Practices

### Count Best Practices

✅ Use for:
- Simple, identical resources
- Conditional resource creation (`count = var.enabled ? 1 : 0`)
- When order-based indexing makes sense

❌ Avoid for:
- Resources that may be added/removed from the middle
- When you need to reference by name
- Complex configurations per resource

### For_Each Best Practices

✅ Use for:
- Resources with unique identifiers
- Maps with different configurations
- When resources may be added/removed
- Better code maintainability

❌ Avoid for:
- Simple numbered iteration where count is clearer
- When the set/map is computed from resource attributes (may cause issues)

## Common Patterns

### Pattern 1: Conditional Resource Set

```hcl
resource "local_file" "optional" {
  for_each = var.create_files ? toset(["a", "b", "c"]) : []
}
```

### Pattern 2: Filtered Map

```hcl
locals {
  prod_servers = {
    for k, v in var.servers : k => v
    if v.environment == "production"
  }
}
```

### Pattern 3: List to Map Conversion

```hcl
locals {
  items_map = {
    for idx, item in var.items_list :
    item => { index = idx }
  }
}
```

## Troubleshooting

**Error: Invalid for_each argument**
- Ensure for_each receives a map or set of strings
- Use `toset()` to convert lists
- Check that the value is known at plan time

**Error: Cannot use count and for_each together**
- Choose one or the other for a resource
- They cannot be used simultaneously

**Resources being recreated unexpectedly**
- With count: changing count value affects indexes
- Use for_each for stable resource addresses

## Next Steps

Proceed to [Lab 09 - Conditionals](../lab-09-conditionals/README.md) to learn advanced conditional logic!

## Additional Resources

- [Count Meta-Argument](https://www.terraform.io/docs/language/meta-arguments/count.html)
- [For_Each Meta-Argument](https://www.terraform.io/docs/language/meta-arguments/for_each.html)
- [Expressions: For Expressions](https://www.terraform.io/docs/language/expressions/for.html)
