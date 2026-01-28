# Lab 09: Conditional Expressions

## Objective

In this lab, you will:
- Master conditional expressions in Terraform
- Use ternary operators effectively
- Implement complex conditional logic
- Combine conditions with count and for_each
- Learn validation and error handling patterns

## Duration

Approximately 30 minutes

## Prerequisites

- Completed Labs 01-08
- Understanding of variables and expressions

## Lab Steps

### Step 1: Create Lab Directory

```bash
mkdir lab-09-conditionals
cd lab-09-conditionals
```

### Step 2: Basic Conditional Expressions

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

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "development"
}

# Basic ternary condition
locals {
  is_production = var.environment == "production"
  file_permission = local.is_production ? "0600" : "0644"
  replica_count = local.is_production ? 3 : 1
}

resource "local_file" "config" {
  filename = "${path.module}/config.txt"
  content  = <<-EOF
    Environment: ${var.environment}
    Is Production: ${local.is_production}
    Replicas: ${local.replica_count}
    Permissions: ${local.file_permission}
  EOF
  file_permission = local.file_permission
}
```

### Step 3: Initialize and Apply

```bash
terraform init
terraform apply
```

Try with different environments:

```bash
terraform apply -var="environment=production"
terraform apply -var="environment=development"
```

### Step 4: Multiple Conditions

Add to `main.tf`:

```hcl
variable "enable_ssl" {
  description = "Enable SSL"
  type        = bool
  default     = false
}

variable "port" {
  description = "Port number"
  type        = number
  default     = 8080
}

# Nested conditionals
locals {
  actual_port = var.enable_ssl ? (
    local.is_production ? 443 : 8443
  ) : (
    local.is_production ? 80 : var.port
  )
  
  protocol = var.enable_ssl ? "https" : "http"
  
  url = "${local.protocol}://localhost:${local.actual_port}"
}

resource "local_file" "server_config" {
  filename = "${path.module}/server.conf"
  content  = <<-EOF
    [server]
    port = ${local.actual_port}
    protocol = ${local.protocol}
    ssl_enabled = ${var.enable_ssl}
    url = ${local.url}
    environment = ${var.environment}
  EOF
}
```

Apply:

```bash
terraform apply -var="enable_ssl=true" -var="environment=production"
```

### Step 5: Conditional Resource Creation

Create `conditional-resources.tf`:

```hcl
variable "enable_backup" {
  description = "Enable backup files"
  type        = bool
  default     = true
}

variable "enable_monitoring" {
  description = "Enable monitoring"
  type        = bool
  default     = false
}

# Conditional with count
resource "local_file" "backup" {
  count    = var.enable_backup ? 1 : 0
  filename = "${path.module}/backup.txt"
  content  = "Backup enabled at ${timestamp()}"
}

# Conditional with for_each
resource "local_file" "monitoring" {
  for_each = var.enable_monitoring ? toset(["cpu", "memory", "disk"]) : []
  
  filename = "${path.module}/monitor-${each.key}.txt"
  content  = "Monitoring ${each.key} metrics"
}
```

Test different combinations:

```bash
terraform apply -var="enable_backup=true" -var="enable_monitoring=true"
terraform apply -var="enable_backup=false" -var="enable_monitoring=false"
```

### Step 6: Conditional Values in Collections

Create `collections.tf`:

```hcl
variable "features" {
  description = "Feature flags"
  type = object({
    caching    = bool
    logging    = bool
    metrics    = bool
    tracing    = bool
  })
  default = {
    caching    = true
    logging    = true
    metrics    = false
    tracing    = false
  }
}

# Build a list of enabled features
locals {
  enabled_features = compact([
    var.features.caching ? "caching" : "",
    var.features.logging ? "logging" : "",
    var.features.metrics ? "metrics" : "",
    var.features.tracing ? "tracing" : "",
  ])
  
  # Or use for expression (better approach)
  enabled_features_v2 = [
    for feature, enabled in var.features : feature if enabled
  ]
  
  feature_count = length(local.enabled_features_v2)
}

resource "local_file" "features" {
  filename = "${path.module}/features.txt"
  content  = <<-EOF
    Enabled Features (${local.feature_count}):
    ${join("\n", [for f in local.enabled_features_v2 : "  - ${f}"])}
    
    Feature Details:
    - Caching: ${var.features.caching ? "enabled" : "disabled"}
    - Logging: ${var.features.logging ? "enabled" : "disabled"}
    - Metrics: ${var.features.metrics ? "enabled" : "disabled"}
    - Tracing: ${var.features.tracing ? "enabled" : "disabled"}
  EOF
}
```

Apply:

```bash
terraform apply
```

### Step 7: Complex Conditional Logic

Create `complex.tf`:

```hcl
variable "tier" {
  description = "Service tier"
  type        = string
  default     = "standard"
  
  validation {
    condition     = contains(["free", "standard", "premium", "enterprise"], var.tier)
    error_message = "Tier must be free, standard, premium, or enterprise."
  }
}

# Complex conditional mapping
locals {
  tier_config = {
    free = {
      cpu       = 1
      memory    = 512
      storage   = 10
      support   = "community"
      features  = ["basic"]
    }
    standard = {
      cpu       = 2
      memory    = 2048
      storage   = 50
      support   = "email"
      features  = ["basic", "ssl"]
    }
    premium = {
      cpu       = 4
      memory    = 8192
      storage   = 200
      support   = "priority"
      features  = ["basic", "ssl", "cdn", "backup"]
    }
    enterprise = {
      cpu       = 8
      memory    = 32768
      storage   = 1000
      support   = "24/7"
      features  = ["basic", "ssl", "cdn", "backup", "ha", "monitoring"]
    }
  }
  
  current_tier = local.tier_config[var.tier]
  
  # Conditional feature checks
  has_ssl        = contains(local.current_tier.features, "ssl")
  has_cdn        = contains(local.current_tier.features, "cdn")
  has_backup     = contains(local.current_tier.features, "backup")
  has_ha         = contains(local.current_tier.features, "ha")
  has_monitoring = contains(local.current_tier.features, "monitoring")
}

resource "local_file" "tier_config" {
  filename = "${path.module}/tier-${var.tier}.json"
  content = jsonencode({
    tier     = var.tier
    cpu      = local.current_tier.cpu
    memory   = local.current_tier.memory
    storage  = local.current_tier.storage
    support  = local.current_tier.support
    features = local.current_tier.features
  })
}

# Create feature-specific files conditionally
resource "local_file" "ssl_config" {
  count    = local.has_ssl ? 1 : 0
  filename = "${path.module}/ssl-config.txt"
  content  = "SSL Certificate configuration for ${var.tier} tier"
}

resource "local_file" "cdn_config" {
  count    = local.has_cdn ? 1 : 0
  filename = "${path.module}/cdn-config.txt"
  content  = "CDN configuration for ${var.tier} tier"
}

resource "local_file" "backup_config" {
  count    = local.has_backup ? 1 : 0
  filename = "${path.module}/backup-config.txt"
  content  = "Backup schedule for ${var.tier} tier: ${local.has_ha ? "Hourly" : "Daily"}"
}
```

Test with different tiers:

```bash
terraform apply -var="tier=free"
terraform apply -var="tier=premium"
terraform apply -var="tier=enterprise"
```

### Step 8: Conditional Outputs

Create `outputs.tf`:

```hcl
output "environment_info" {
  description = "Environment information"
  value = {
    environment   = var.environment
    is_production = local.is_production
    url           = local.url
    replicas      = local.replica_count
    ssl_enabled   = var.enable_ssl
  }
}

output "tier_summary" {
  description = "Service tier summary"
  value = {
    tier           = var.tier
    resources      = local.current_tier
    ssl_configured = local.has_ssl
    cdn_configured = local.has_cdn
    ha_enabled     = local.has_ha
  }
}

output "enabled_features" {
  description = "List of enabled features"
  value       = local.enabled_features_v2
}

output "backup_status" {
  description = "Backup configuration status"
  value       = var.enable_backup ? "Backup file created" : "Backup disabled"
}

output "monitoring_status" {
  description = "Monitoring status"
  value = var.enable_monitoring ? {
    enabled = true
    metrics = ["cpu", "memory", "disk"]
  } : {
    enabled = false
    metrics = []
  }
}
```

View outputs:

```bash
terraform output
terraform output -json | jq .
```

### Step 9: Using Conditional with Lookups

Create `lookups.tf`:

```hcl
variable "region" {
  description = "Deployment region"
  type        = string
  default     = "us-east"
}

locals {
  # Region-specific configurations
  region_configs = {
    "us-east" = {
      timezone  = "America/New_York"
      locale    = "en_US"
      currency  = "USD"
    }
    "us-west" = {
      timezone  = "America/Los_Angeles"
      locale    = "en_US"
      currency  = "USD"
    }
    "eu-west" = {
      timezone  = "Europe/London"
      locale    = "en_GB"
      currency  = "EUR"
    }
    "ap-south" = {
      timezone  = "Asia/Tokyo"
      locale    = "ja_JP"
      currency  = "JPY"
    }
  }
  
  # Get region config with fallback
  region_config = lookup(local.region_configs, var.region, {
    timezone  = "UTC"
    locale    = "en_US"
    currency  = "USD"
  })
  
  # Conditional based on region
  is_us_region = startswith(var.region, "us-")
  is_eu_region = startswith(var.region, "eu-")
  is_ap_region = startswith(var.region, "ap-")
}

resource "local_file" "region_config" {
  filename = "${path.module}/region-${var.region}.conf"
  content  = <<-EOF
    [regional-settings]
    region = ${var.region}
    timezone = ${local.region_config.timezone}
    locale = ${local.region_config.locale}
    currency = ${local.region_config.currency}
    
    [compliance]
    gdpr_required = ${local.is_eu_region}
    ccpa_required = ${local.is_us_region}
  EOF
}
```

Test with different regions:

```bash
terraform apply -var="region=eu-west"
terraform apply -var="region=us-east"
```

### Step 10: Error Handling with Conditionals

Create `validation.tf`:

```hcl
variable "instance_size" {
  description = "Instance size"
  type        = string
  default     = "medium"
}

variable "storage_size" {
  description = "Storage size in GB"
  type        = number
  default     = 100
}

# Validation using conditionals
locals {
  valid_sizes = ["small", "medium", "large", "xlarge"]
  
  size_valid = contains(local.valid_sizes, var.instance_size)
  
  storage_valid = var.storage_size >= 10 && var.storage_size <= 10000
  
  # Error message using conditional
  validation_errors = compact([
    !local.size_valid ? "Invalid instance size: ${var.instance_size}" : "",
    !local.storage_valid ? "Storage must be between 10 and 10000 GB" : "",
  ])
  
  configuration_valid = length(local.validation_errors) == 0
}

resource "local_file" "validation_result" {
  filename = "${path.module}/validation.txt"
  content  = <<-EOF
    Validation Results
    ==================
    Configuration Valid: ${local.configuration_valid}
    
    ${length(local.validation_errors) > 0 ? "Errors:\n${join("\n", local.validation_errors)}" : "No errors found"}
    
    Settings:
    - Instance Size: ${var.instance_size} ${local.size_valid ? "✓" : "✗"}
    - Storage Size: ${var.storage_size}GB ${local.storage_valid ? "✓" : "✗"}
  EOF
}

# Only create production config if valid
resource "local_file" "production_config" {
  count = local.configuration_valid && local.is_production ? 1 : 0
  
  filename = "${path.module}/production.conf"
  content  = "Production configuration validated and created"
}
```

Apply:

```bash
terraform apply
```

### Step 11: Dynamic Blocks with Conditionals

Create `dynamic-blocks.tf`:

```hcl
variable "security_rules" {
  description = "Security rules to apply"
  type = object({
    enable_ssh   = bool
    enable_http  = bool
    enable_https = bool
    enable_mysql = bool
  })
  default = {
    enable_ssh   = true
    enable_http  = true
    enable_https = true
    enable_mysql = false
  }
}

locals {
  # Build security rules dynamically
  security_config = {
    ssh   = var.security_rules.enable_ssh ? { port = 22, protocol = "tcp" } : null
    http  = var.security_rules.enable_http ? { port = 80, protocol = "tcp" } : null
    https = var.security_rules.enable_https ? { port = 443, protocol = "tcp" } : null
    mysql = var.security_rules.enable_mysql ? { port = 3306, protocol = "tcp" } : null
  }
  
  # Filter out null values
  active_rules = {
    for k, v in local.security_config : k => v if v != null
  }
}

resource "local_file" "security_config" {
  filename = "${path.module}/security-rules.conf"
  content  = <<-EOF
    Security Rules Configuration
    ============================
    
    Active Rules (${length(local.active_rules)}):
    ${join("\n", [for name, rule in local.active_rules : "  ${name}: port ${rule.port}/${rule.protocol}"])}
  EOF
}
```

Apply:

```bash
terraform apply
```

### Step 12: Clean Up

```bash
terraform destroy
```

## Key Concepts Learned

### 1. Ternary Operator

```hcl
condition ? true_value : false_value
```

Examples:
```hcl
local.is_prod ? "0600" : "0644"
var.enabled ? 1 : 0
var.ssl ? 443 : 80
```

### 2. Conditional Resource Creation

```hcl
# With count
resource "type" "name" {
  count = var.enabled ? 1 : 0
}

# With for_each
resource "type" "name" {
  for_each = var.enabled ? var.map : {}
}
```

### 3. Conditional Values in Lists

```hcl
# Using compact
compact([
  var.a ? "value_a" : "",
  var.b ? "value_b" : "",
])

# Using for (preferred)
[for k, v in var.map : k if v.enabled]
```

### 4. Nested Conditionals

```hcl
var.ssl ? (
  var.prod ? 443 : 8443
) : (
  var.prod ? 80 : 8080
)
```

## Challenge Exercise

Create a comprehensive deployment configuration that:

1. Takes variables for environment, region, and tier
2. Uses conditional logic to determine resource configurations
3. Creates different files based on feature flags
4. Implements validation logic
5. Outputs a complete deployment summary with all conditionals

<details>
<summary>Solution (click to expand)</summary>

```hcl
terraform {
  required_version = ">= 1.0"
  required_providers {
    local = { source = "hashicorp/local", version = "~> 2.0" }
  }
}

variable "environment" {
  type    = string
  default = "dev"
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Must be dev, staging, or prod."
  }
}

variable "region" {
  type    = string
  default = "us-east"
}

variable "tier" {
  type    = string
  default = "standard"
}

variable "features" {
  type = object({
    ha      = bool
    backup  = bool
    cdn     = bool
  })
  default = {
    ha     = false
    backup = true
    cdn    = false
  }
}

locals {
  is_prod = var.environment == "prod"
  
  replicas = local.is_prod ? (var.features.ha ? 5 : 3) : 1
  
  backup_schedule = var.features.backup ? (
    local.is_prod ? "hourly" : "daily"
  ) : "disabled"
  
  tier_limits = {
    free     = { cpu = 1, memory = 512 }
    standard = { cpu = 2, memory = 2048 }
    premium  = { cpu = 4, memory = 8192 }
  }
  
  resources = local.tier_limits[var.tier]
  
  enabled_features = [
    for k, v in var.features : k if v
  ]
}

resource "local_file" "deployment" {
  filename = "${path.module}/deployment.yaml"
  content  = <<-EOF
    environment: ${var.environment}
    region: ${var.region}
    tier: ${var.tier}
    replicas: ${local.replicas}
    backup: ${local.backup_schedule}
    resources:
      cpu: ${local.resources.cpu}
      memory: ${local.resources.memory}
    features: [${join(", ", local.enabled_features)}]
  EOF
}

resource "local_file" "ha_config" {
  count    = var.features.ha ? 1 : 0
  filename = "${path.module}/ha-config.txt"
  content  = "High Availability: ${local.replicas} replicas"
}

output "deployment_summary" {
  value = {
    environment = var.environment
    is_production = local.is_prod
    replicas = local.replicas
    features = local.enabled_features
    backup = local.backup_schedule
  }
}
```
</details>

## Best Practices

✅ **DO:**
- Use locals for complex conditional logic
- Prefer `for` expressions over `compact`
- Add validation rules to catch errors early
- Keep conditionals readable
- Document complex conditions

❌ **DON'T:**
- Nest conditionals too deeply
- Use conditionals for provider selection
- Create overly complex conditional chains
- Forget about readability

## Common Patterns

### Pattern 1: Boolean to Count

```hcl
count = var.enabled ? 1 : 0
```

### Pattern 2: Environment-Based Values

```hcl
local.value = var.env == "prod" ? "production_value" : "default_value"
```

### Pattern 3: Feature Flags

```hcl
resource "type" "name" {
  for_each = var.enable_feature ? var.items : {}
}
```

## Troubleshooting

**Error: Invalid conditional result types**
- Both branches must return the same type
- Fix: Ensure true and false branches have matching types

**Unexpected null values**
- Use `try()` or `coalesce()` for safe defaults
- Example: `try(var.optional, "default")`

**Complex conditionals hard to read**
- Break into multiple locals
- Add comments explaining logic

## Next Steps

Proceed to [Lab 10 - Provisioners](../lab-10-provisioners/README.md) to complete the lab series!

## Additional Resources

- [Terraform Conditional Expressions](https://www.terraform.io/docs/language/expressions/conditionals.html)
- [Terraform Functions](https://www.terraform.io/docs/language/functions/index.html)
- [Variable Validation](https://www.terraform.io/docs/language/values/variables.html#custom-validation-rules)
