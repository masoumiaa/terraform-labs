# Lab 06: Terraform State Management

## Objective

In this lab, you will:
- Understand what Terraform state is and why it's important
- Learn how to inspect and manipulate state
- Work with state commands
- Understand state locking
- Learn best practices for state management
- Import existing resources into state

## Duration

Approximately 30 minutes

## Prerequisites

- Completed Labs 01-05
- Understanding of Terraform workflow

## Lab Steps

### Step 1: Create Lab Directory

```bash
mkdir lab-06-state
cd lab-06-state
```

### Step 2: Create Initial Configuration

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

variable "resource_count" {
  description = "Number of resources to create"
  type        = number
  default     = 3
}

# Create random IDs
resource "random_id" "servers" {
  count       = var.resource_count
  byte_length = 4
}

# Create configuration files
resource "local_file" "configs" {
  count           = var.resource_count
  filename        = "${path.module}/server-${count.index}.conf"
  content         = <<-EOF
    Server ${count.index}
    ID: ${random_id.servers[count.index].hex}
    Created: ${timestamp()}
  EOF
  file_permission = "0644"
}

# Create a single resource
resource "local_file" "main_config" {
  filename = "${path.module}/main.conf"
  content  = <<-EOF
    Main Configuration
    ==================
    Total Servers: ${var.resource_count}
    Server IDs: ${join(", ", random_id.servers[*].hex)}
  EOF
  file_permission = "0644"
}
```

### Step 3: Initialize and Apply

```bash
terraform init
terraform apply
```

### Step 4: Inspect the State File

View the state file:

**Windows:**
```powershell
Get-Content terraform.tfstate | ConvertFrom-Json | ConvertTo-Json -Depth 10
```

**Linux/Mac:**
```bash
cat terraform.tfstate | jq .
```

### Step 5: Using State Commands

List all resources in state:

```bash
terraform state list
```

Show details of a specific resource:

```bash
terraform state show local_file.main_config
terraform state show 'random_id.servers[0]'
```

### Step 6: Move Resources in State

Rename a resource in the state:

```bash
terraform state mv 'local_file.main_config' 'local_file.primary_config'
```

This will fail because the resource doesn't exist in the configuration with the new name. Undo it:

```bash
terraform state mv 'local_file.primary_config' 'local_file.main_config'
```

### Step 7: Properly Rename a Resource

Update `main.tf` - change the resource name:

```hcl
# Change from local_file.main_config to:
resource "local_file" "primary_config" {
  filename = "${path.module}/main.conf"
  content  = <<-EOF
    Primary Configuration
    =====================
    Total Servers: ${var.resource_count}
    Server IDs: ${join(", ", random_id.servers[*].hex)}
  EOF
  file_permission = "0644"
}
```

Plan to see what Terraform wants to do:

```bash
terraform plan
```

You'll see it wants to destroy `main_config` and create `primary_config`. Instead, move it in state:

```bash
terraform state mv 'local_file.main_config' 'local_file.primary_config'
```

Now plan again:

```bash
terraform plan
```

Only minor changes should be detected (the content).

### Step 8: Remove Resources from State

Remove a resource from state without destroying it:

```bash
terraform state rm 'local_file.configs[2]'
```

The file still exists, but Terraform no longer manages it. Verify:

```bash
terraform state list
```

Plan to see what Terraform will do:

```bash
terraform plan
```

Terraform wants to create it again since it's in the configuration but not in state.

### Step 9: Import Resource Back

Import the resource back into state:

```bash
terraform import 'local_file.configs[2]' './server-2.conf'
```

Verify it's back:

```bash
terraform state list
terraform state show 'local_file.configs[2]'
```

### Step 10: Pull and Push State

Pull the current state to a local file:

```bash
terraform state pull > backup-state.json
```

View the backup:

**Windows:**
```powershell
Get-Content backup-state.json | ConvertFrom-Json | ConvertTo-Json -Depth 10
```

**Linux/Mac:**
```bash
cat backup-state.json | jq .
```

### Step 11: Working with State Versions

Create a change:

```bash
terraform apply -var="resource_count=5"
```

Check state file version history:

```bash
dir terraform.tfstate*
```

or

```bash
ls -la terraform.tfstate*
```

You should see `terraform.tfstate` and `terraform.tfstate.backup`.

### Step 12: Examining State Structure

Create `examine_state.tf`:

```hcl
# Create resources to examine state structure
resource "random_pet" "example" {
  length = 2
}

resource "local_file" "state_info" {
  filename = "${path.module}/state-info.txt"
  content  = <<-EOF
    State Information
    =================
    
    This file is managed by Terraform.
    
    Resource Address: local_file.state_info
    Random Pet Name: ${random_pet.example.id}
    
    State file contains:
    - Resource definitions
    - Resource attributes
    - Dependencies
    - Provider configurations
    - Outputs
    
    State Version: Check terraform.tfstate for version
  EOF
}
```

Apply:

```bash
terraform apply
```

### Step 13: Replace Resources

Force replacement of a resource:

```bash
terraform apply -replace='random_pet.example'
```

This destroys and recreates the resource, similar to `taint` in older versions.

### Step 14: State Locking

Create `backend.tf` to demonstrate state locking concepts:

```hcl
# Note: For local backend, state locking is automatic
# This demonstrates the concept

terraform {
  backend "local" {
    path = "terraform.tfstate"
  }
}
```

Try to run two terraform operations simultaneously (open two terminals):

Terminal 1:
```bash
terraform apply
```

Terminal 2 (quickly):
```bash
terraform plan
```

You should see a state lock error in Terminal 2.

### Step 15: Viewing State Lineage

Create `outputs.tf`:

```hcl
output "state_metadata" {
  description = "Information about state"
  value = {
    total_resources = length(flatten([
      random_id.servers,
      local_file.configs,
      [local_file.primary_config],
      [random_pet.example],
      [local_file.state_info]
    ]))
    server_ids = random_id.servers[*].hex
  }
}
```

View outputs:

```bash
terraform output
```

### Step 16: Clean Up Specific Resources

Remove specific resources:

```bash
terraform destroy -target='local_file.configs'
```

Then destroy everything else:

```bash
terraform destroy
```

## Key Concepts Learned

### 1. What is Terraform State?

State is Terraform's record of:
- Resources managed by Terraform
- Resource attributes and metadata
- Dependencies between resources
- Mapping between configuration and real infrastructure

### 2. State File Structure

```json
{
  "version": 4,
  "terraform_version": "1.x.x",
  "serial": 1,
  "lineage": "unique-id",
  "outputs": {},
  "resources": []
}
```

### 3. Important State Commands

```bash
terraform state list                    # List all resources
terraform state show <resource>         # Show resource details
terraform state mv <source> <dest>      # Move/rename resource
terraform state rm <resource>           # Remove from state
terraform state pull                    # Download state
terraform state push                    # Upload state
terraform state replace-provider        # Change provider
```

### 4. State Best Practices

✅ **DO:**
- Store state remotely for teams
- Enable state locking
- Backup state regularly
- Use version control for configurations (not state)
- Encrypt state at rest
- Limit state access

❌ **DON'T:**
- Manually edit state files
- Commit state to version control (except for learning)
- Share state files insecurely
- Use local state for production

## Challenge Exercise

Create a configuration demonstrating state manipulation:

1. Create 5 resources of different types
2. Export the state to a backup file
3. Remove 2 resources from state without destroying them
4. Rename 1 resource using state mv
5. Import the removed resources back
6. Create a summary showing all state operations performed

<details>
<summary>Solution (click to expand)</summary>

`main.tf`:
```hcl
terraform {
  required_version = ">= 1.0"
  required_providers {
    local  = { source = "hashicorp/local", version = "~> 2.0" }
    random = { source = "hashicorp/random", version = "~> 3.0" }
  }
}

resource "random_id" "id1" {
  byte_length = 4
}

resource "random_id" "id2" {
  byte_length = 4
}

resource "random_pet" "pet1" {
  length = 2
}

resource "local_file" "file1" {
  filename = "${path.module}/file1.txt"
  content  = "File 1: ${random_id.id1.hex}"
}

resource "local_file" "file2" {
  filename = "${path.module}/file2.txt"
  content  = "File 2: ${random_id.id2.hex}"
}
```

Commands to execute:
```bash
# 1. Apply initial configuration
terraform apply -auto-approve

# 2. Backup state
terraform state pull > state-backup.json

# 3. Remove resources from state
terraform state rm random_id.id2
terraform state rm local_file.file2

# 4. Rename a resource in both config and state
# First update main.tf to rename random_pet.pet1 to random_pet.primary_pet
# Then:
terraform state mv random_pet.pet1 random_pet.primary_pet

# 5. Import removed resources back
terraform import random_id.id2 "$(terraform show -json state-backup.json | jq -r '.values.root_module.resources[] | select(.address==\"random_id.id2\") | .values.id')"
terraform import local_file.file2 ./file2.txt

# 6. Verify all resources
terraform state list
```

`summary.txt`:
```bash
echo "State Operations Summary" > summary.txt
echo "========================" >> summary.txt
echo "1. Created 5 resources" >> summary.txt
echo "2. Backed up state to state-backup.json" >> summary.txt
echo "3. Removed 2 resources from state" >> summary.txt
echo "4. Renamed 1 resource" >> summary.txt
echo "5. Imported 2 resources back" >> summary.txt
echo "" >> summary.txt
echo "Final resource count:" >> summary.txt
terraform state list | wc -l >> summary.txt
```
</details>

## Advanced Topics

### 1. State Locking

Prevents concurrent modifications:
- Automatic with most remote backends
- Local backend uses file locking
- Can force unlock: `terraform force-unlock <lock-id>`

### 2. Remote State

```hcl
terraform {
  backend "s3" {
    bucket = "my-terraform-state"
    key    = "prod/terraform.tfstate"
    region = "us-east-1"
    encrypt = true
    dynamodb_table = "terraform-locks"
  }
}
```

### 3. State Refresh

```bash
terraform refresh  # Update state from real infrastructure
terraform apply -refresh-only  # Safer alternative
```

### 4. Sensitive Data in State

State files contain ALL resource attributes, including sensitive data:
- Passwords
- Private keys
- API tokens

**Solution:** Encrypt state, restrict access, use secrets management.

## Troubleshooting

**Error: State locked**
- Wait for other operation to complete
- Force unlock if needed: `terraform force-unlock <id>`

**Error: State file corrupt**
- Restore from backup
- Use `terraform.tfstate.backup`

**Error: Resource in state but not in config**
- Remove from state: `terraform state rm`
- Or add back to configuration

**Error: Drift detected**
- Run `terraform plan` to see differences
- Use `terraform apply -refresh-only` to update state

## Next Steps

Proceed to [Lab 07 - Modules](../lab-07-modules/README.md) to learn how to organize and reuse Terraform code!

## Additional Resources

- [Terraform State Documentation](https://www.terraform.io/docs/language/state/index.html)
- [State Command Reference](https://www.terraform.io/docs/cli/commands/state/index.html)
- [Backend Configuration](https://www.terraform.io/docs/language/settings/backends/index.html)
