# Lab 10: Provisioners and Connections

## Objective

In this lab, you will:
- Understand Terraform provisioners
- Use local-exec and remote-exec provisioners
- Work with file provisioners
- Handle provisioner failures
- Learn when (and when not) to use provisioners
- Understand provisioner best practices

## Duration

Approximately 35 minutes

## Prerequisites

- Completed Labs 01-09
- Understanding of Terraform workflow
- Basic command line knowledge

## Lab Steps

### Step 1: Create Lab Directory

```bash
mkdir lab-10-provisioners
cd lab-10-provisioners
```

### Step 2: Understanding Local-Exec Provisioner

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

# Generate a random ID
resource "random_id" "server" {
  byte_length = 4
  
  provisioner "local-exec" {
    command = "echo Server ID ${self.hex} created at $(date)"
  }
}

# Create a file with local-exec provisioner
resource "local_file" "config" {
  filename = "${path.module}/config.txt"
  content  = "Server ID: ${random_id.server.hex}"
  
  provisioner "local-exec" {
    command = "echo Config file created: ${self.filename}"
  }
  
  provisioner "local-exec" {
    when    = destroy
    command = "echo Config file will be destroyed: ${self.filename}"
  }
}
```

### Step 3: Initialize and Apply

```bash
terraform init
terraform apply
```

Watch the output from the provisioners.

### Step 4: Working Directory and Environment

Add to `main.tf`:

```hcl
resource "local_file" "script_output" {
  filename = "${path.module}/output.txt"
  content  = "Initial content"
  
  provisioner "local-exec" {
    command     = "echo Current directory: $(pwd) > ${path.module}/working-dir.txt"
    working_dir = path.module
  }
  
  provisioner "local-exec" {
    command = "echo Environment: $TERRAFORM_ENV, Resource: $RESOURCE_NAME"
    
    environment = {
      TERRAFORM_ENV = "lab-10"
      RESOURCE_NAME = "script_output"
      SERVER_ID     = random_id.server.hex
    }
  }
}
```

Apply:

```bash
terraform apply
```

Check the created files:

**Windows:**
```powershell
Get-Content working-dir.txt
```

**Linux/Mac:**
```bash
cat working-dir.txt
```

### Step 5: Platform-Specific Commands

Create `platform-specific.tf`:

```hcl
locals {
  is_windows = substr(pathexpand("~"), 0, 1) == "/" ? false : true
}

resource "local_file" "platform_test" {
  filename = "${path.module}/platform.txt"
  content  = "Platform-specific commands"
  
  # Windows-specific command
  provisioner "local-exec" {
    command     = local.is_windows ? "echo Windows System > ${path.module}/platform-info.txt" : "echo Linux/Mac System > ${path.module}/platform-info.txt"
    interpreter = local.is_windows ? ["PowerShell", "-Command"] : ["bash", "-c"]
  }
}
```

Apply:

```bash
terraform apply
```

### Step 6: File Provisioner Simulation

Create `file-operations.tf`:

```hcl
# Create source files
resource "local_file" "source_files" {
  for_each = toset(["app", "config", "data"])
  
  filename = "${path.module}/source/${each.key}.txt"
  content  = "Source ${each.key} file content"
  
  provisioner "local-exec" {
    command = local.is_windows ? "if not exist ${path.module}\\source mkdir ${path.module}\\source" : "mkdir -p ${path.module}/source"
  }
}

# Simulate copying files
resource "local_file" "destination_marker" {
  filename = "${path.module}/copy-complete.txt"
  content  = "Files copied successfully"
  
  depends_on = [local_file.source_files]
  
  provisioner "local-exec" {
    command = local.is_windows ? "echo Copying files... && timeout /t 2 /nobreak" : "echo 'Copying files...' && sleep 2"
  }
  
  provisioner "local-exec" {
    command = "echo Copy operation completed"
  }
}
```

Apply:

```bash
terraform apply
```

### Step 7: Handling Failures

Create `failure-handling.tf`:

```hcl
resource "local_file" "with_failure_handling" {
  filename = "${path.module}/failure-test.txt"
  content  = "Testing failure handling"
  
  # This provisioner might fail
  provisioner "local-exec" {
    command     = "exit 0"  # Change to "exit 1" to test failure
    on_failure  = continue   # Options: fail (default) or continue
  }
  
  provisioner "local-exec" {
    command = "echo This runs even if previous provisioner fails (when on_failure=continue)"
  }
}

resource "local_file" "failure_critical" {
  filename = "${path.module}/critical.txt"
  content  = "Critical operation"
  
  provisioner "local-exec" {
    command    = "echo Critical provisioner"
    on_failure = fail  # This is the default
  }
}
```

Apply:

```bash
terraform apply
```

Test failure by changing `exit 0` to `exit 1`:

```bash
terraform apply
```

### Step 8: Creation vs Destruction Provisioners

Create `lifecycle-provisioners.tf`:

```hcl
resource "random_id" "deployment" {
  byte_length = 4
  
  # Runs when resource is created
  provisioner "local-exec" {
    command = "echo Deployment ${self.hex} starting..."
  }
  
  # Runs when resource is destroyed
  provisioner "local-exec" {
    when    = destroy
    command = "echo Deployment ${self.hex} cleanup starting..."
  }
}

resource "local_file" "deployment_config" {
  filename = "${path.module}/deployment-${random_id.deployment.hex}.conf"
  content  = <<-EOF
    Deployment Configuration
    ========================
    ID: ${random_id.deployment.hex}
    Created: ${timestamp()}
  EOF
  
  provisioner "local-exec" {
    command = "echo Configuration file ${self.filename} created"
  }
  
  provisioner "local-exec" {
    when    = destroy
    command = "echo Cleaning up configuration ${self.filename}"
  }
}
```

Apply and then destroy to see both provisioners:

```bash
terraform apply
terraform destroy
```

### Step 9: Complex Provisioner Scenarios

Create `complex.tf`:

```hcl
variable "deployment_name" {
  description = "Name of the deployment"
  type        = string
  default     = "webapp"
}

locals {
  timestamp = formatdate("YYYY-MM-DD-hhmm", timestamp())
  log_file  = "${path.module}/logs/deployment-${local.timestamp}.log"
}

# Create log directory
resource "local_file" "log_dir_marker" {
  filename = "${path.module}/logs/.gitkeep"
  content  = ""
  
  provisioner "local-exec" {
    command = local.is_windows ? "if not exist ${path.module}\\logs mkdir ${path.module}\\logs" : "mkdir -p ${path.module}/logs"
  }
}

# Deployment with multiple provisioners
resource "random_id" "app_id" {
  byte_length = 4
  
  depends_on = [local_file.log_dir_marker]
  
  # Pre-deployment check
  provisioner "local-exec" {
    command = "echo [$(date)] Pre-deployment check for ${var.deployment_name}"
  }
  
  # Deployment
  provisioner "local-exec" {
    command = local.is_windows ? "echo [%date% %time%] Deploying ${var.deployment_name} with ID ${self.hex} >> ${local.log_file}" : "echo \"[$(date)] Deploying ${var.deployment_name} with ID ${self.hex}\" >> ${local.log_file}"
  }
  
  # Post-deployment
  provisioner "local-exec" {
    command = "echo [$(date)] Post-deployment tasks for ${var.deployment_name}"
  }
  
  # Health check simulation
  provisioner "local-exec" {
    command = "echo [$(date)] Health check passed for ${var.deployment_name}"
  }
}

resource "local_file" "deployment_summary" {
  filename = "${path.module}/deployment-summary.txt"
  content  = <<-EOF
    Deployment Summary
    ==================
    Name: ${var.deployment_name}
    ID: ${random_id.app_id.hex}
    Timestamp: ${local.timestamp}
    Log File: ${local.log_file}
  EOF
  
  depends_on = [random_id.app_id]
}
```

Apply:

```bash
terraform apply -var="deployment_name=myapp"
```

### Step 10: Null Resource with Provisioners

Create `null-resource.tf`:

```hcl
# Note: null_resource is primarily for provisioners
resource "terraform_data" "setup_tasks" {
  # Modern replacement for null_resource
  
  triggers_replace = {
    always_run = timestamp()  # Change to a stable value in production
  }
  
  provisioner "local-exec" {
    command = "echo Running setup tasks..."
  }
  
  provisioner "local-exec" {
    command = "echo Task 1: Initialize environment"
  }
  
  provisioner "local-exec" {
    command = "echo Task 2: Verify prerequisites"
  }
  
  provisioner "local-exec" {
    command = "echo Task 3: Setup complete"
  }
}

# Provisioner that runs only once (unless triggered manually)
resource "terraform_data" "one_time_setup" {
  provisioner "local-exec" {
    command = "echo One-time setup executed"
  }
}
```

Apply:

```bash
terraform apply
```

### Step 11: Best Practices Example

Create `best-practices.tf`:

```hcl
# GOOD: Use provisioners only when necessary
# This example shows appropriate use cases

# Use case 1: Logging/notification
resource "random_id" "resource_id" {
  byte_length = 4
  
  # Acceptable: Logging for audit trail
  provisioner "local-exec" {
    command = "echo Resource ${self.hex} created >> audit.log"
  }
}

# Use case 2: Integration with external system (when no provider exists)
resource "local_file" "external_integration" {
  filename = "${path.module}/external.txt"
  content  = "Integrated system"
  
  # Acceptable: Calling external API (when no better option exists)
  provisioner "local-exec" {
    command = "echo Notifying external system about ${self.filename}"
  }
}

# BAD EXAMPLES (Anti-patterns - documented for learning):

# Anti-pattern 1: Don't use provisioners for resource configuration
# WRONG:
# resource "local_file" "bad_example" {
#   provisioner "local-exec" {
#     command = "configure_resource.sh"  # Should use proper resource attributes
#   }
# }

# Anti-pattern 2: Don't use provisioners for complex orchestration
# WRONG:
# resource "local_file" "bad_orchestration" {
#   provisioner "local-exec" {
#     command = "complex_deployment_script.sh"  # Use proper tools like Ansible
#   }
# }
```

### Step 12: Create Outputs

Create `outputs.tf`:

```hcl
output "deployment_info" {
  description = "Deployment information"
  value = {
    deployment_name = var.deployment_name
    app_id         = random_id.app_id.hex
    server_id      = random_id.server.hex
    timestamp      = local.timestamp
  }
}

output "created_files" {
  description = "List of created files"
  value = [
    local_file.config.filename,
    local_file.script_output.filename,
    local_file.deployment_summary.filename
  ]
}

output "provisioner_usage_notes" {
  description = "Important notes about provisioner usage"
  value = <<-EOF
    Provisioners should be used as a last resort:
    - They make infrastructure less predictable
    - They can't be planned accurately
    - They run during apply, not plan
    - Consider alternatives: cloud-init, configuration management tools
  EOF
}
```

View outputs:

```bash
terraform output
```

### Step 13: Testing Destroy Provisioners

```bash
terraform destroy
```

Watch the destroy-time provisioners execute.

## Key Concepts Learned

### 1. Types of Provisioners

**local-exec:**
- Runs commands on the machine running Terraform
- Good for: Local scripts, API calls, notifications

**remote-exec (for actual remote hosts):**
- Runs commands on the remote resource
- Requires connection configuration
- Not demonstrated with local provider

**file (for actual remote hosts):**
- Copies files to remote resource
- Requires connection configuration

### 2. Provisioner Execution

```hcl
resource "type" "name" {
  # Creation-time (default)
  provisioner "local-exec" {
    command = "echo created"
  }
  
  # Destruction-time
  provisioner "local-exec" {
    when    = destroy
    command = "echo destroyed"
  }
}
```

### 3. Failure Handling

```hcl
provisioner "local-exec" {
  command    = "command"
  on_failure = continue  # or fail (default)
}
```

### 4. Self Reference

```hcl
provisioner "local-exec" {
  command = "echo ${self.id}"  # Reference the current resource
}
```

## When to Use Provisioners

### ✅ Acceptable Use Cases:

1. **Logging/Auditing:** Record events in external systems
2. **Notifications:** Send alerts about infrastructure changes
3. **Bridge to External Systems:** When no provider exists
4. **One-time Setup:** Tasks that don't fit resource model

### ❌ Avoid Provisioners For:

1. **Resource Configuration:** Use resource attributes instead
2. **Software Installation:** Use cloud-init, user_data, or AMIs
3. **Complex Orchestration:** Use Ansible, Chef, Puppet
4. **State Management:** Use Terraform resources
5. **Regular Operations:** Use configuration management tools

## Better Alternatives to Provisioners

1. **cloud-init/user_data:** For instance initialization
2. **Configuration Management:** Ansible, Chef, Puppet for configuration
3. **Custom Providers:** Write a provider for your use case
4. **Pre-baked Images:** AMIs, Docker images with configuration built-in
5. **External Tools:** Triggered by Terraform but managed separately

## Challenge Exercise

Create a deployment simulation that:

1. Uses provisioners to simulate a multi-stage deployment
2. Implements proper error handling
3. Creates deployment logs
4. Has both creation and destruction hooks
5. Includes rollback procedures

<details>
<summary>Solution (click to expand)</summary>

```hcl
terraform {
  required_version = ">= 1.0"
  required_providers {
    local  = { source = "hashicorp/local", version = "~> 2.0" }
    random = { source = "hashicorp/random", version = "~> 3.0" }
  }
}

variable "app_name" {
  default = "myapp"
}

locals {
  deployment_id = formatdate("YYYYMMDDhhmmss", timestamp())
  log_dir      = "${path.module}/deployment-logs"
}

# Setup
resource "terraform_data" "pre_deploy" {
  provisioner "local-exec" {
    command = "mkdir -p ${local.log_dir}"
  }
  
  provisioner "local-exec" {
    command = "echo '[${timestamp()}] Starting deployment ${local.deployment_id}' >> ${local.log_dir}/deployment.log"
  }
}

# Deploy
resource "random_id" "deploy_id" {
  byte_length = 4
  depends_on  = [terraform_data.pre_deploy]
  
  provisioner "local-exec" {
    command = "echo '[${timestamp()}] Stage 1: Building ${var.app_name}' >> ${local.log_dir}/deployment.log"
  }
  
  provisioner "local-exec" {
    command     = "sleep 1 && echo '[${timestamp()}] Stage 2: Testing ${var.app_name}' >> ${local.log_dir}/deployment.log"
    on_failure  = continue
  }
  
  provisioner "local-exec" {
    command = "echo '[${timestamp()}] Stage 3: Deploying ${var.app_name} (${self.hex})' >> ${local.log_dir}/deployment.log"
  }
  
  provisioner "local-exec" {
    when    = destroy
    command = "echo '[${timestamp()}] Rollback: Removing ${var.app_name} (${self.hex})' >> ${local.log_dir}/deployment.log"
  }
}

resource "local_file" "deployment_complete" {
  filename   = "${local.log_dir}/deployment-${local.deployment_id}.txt"
  content    = "Deployment ${random_id.deploy_id.hex} completed for ${var.app_name}"
  depends_on = [random_id.deploy_id]
  
  provisioner "local-exec" {
    command = "echo '[${timestamp()}] Deployment completed successfully' >> ${local.log_dir}/deployment.log"
  }
}

output "deployment_summary" {
  value = {
    app         = var.app_name
    deploy_id   = random_id.deploy_id.hex
    timestamp   = local.deployment_id
    log_dir     = local.log_dir
  }
}
```
</details>

## Best Practices

✅ **DO:**
- Use provisioners as a last resort
- Handle failures gracefully
- Log provisioner actions
- Keep commands simple and idempotent
- Use destroy provisioners for cleanup

❌ **DON'T:**
- Use provisioners for standard resource configuration
- Create complex orchestration logic
- Depend on provisioner success for critical operations
- Use provisioners when a proper resource exists
- Forget that provisioners don't participate in plan

## Troubleshooting

**Provisioner fails but resource created**
- Resource is marked as "tainted" in older Terraform versions
- Use `terraform apply -replace` to recreate

**Destroy provisioner not running**
- Ensure resource metadata is in state
- Destroy provisioners can't reference other resources

**Command not found**
- Check PATH in the execution environment
- Use absolute paths when possible

**Platform compatibility issues**
- Use conditional logic for Windows vs Linux/Mac
- Test on all target platforms

## Summary

Congratulations! You've completed all 10 Terraform labs. You've learned:

1. ✅ Basic Terraform workflow
2. ✅ Variables and outputs
3. ✅ Multiple resources
4. ✅ Dependencies
5. ✅ Data sources
6. ✅ State management
7. ✅ Modules
8. ✅ Count and for_each
9. ✅ Conditionals
10. ✅ Provisioners

## Next Steps

- Explore cloud providers (AWS, Azure, GCP)
- Learn about remote state backends
- Study Terraform workspaces
- Practice with real-world scenarios
- Contribute to Terraform modules
- Get Terraform certified

## Additional Resources

- [Terraform Provisioners Documentation](https://www.terraform.io/docs/language/resources/provisioners/syntax.html)
- [Provisioners Without a Resource](https://www.terraform.io/docs/language/resources/provisioners/null_resource.html)
- [When to Use Provisioners](https://www.terraform.io/docs/language/resources/provisioners/index.html#provisioners-are-a-last-resort)

---

**Congratulations on completing all 10 Terraform labs!** 🎉
