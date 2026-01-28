# Lab 04: Resource Dependencies

## Objective

In this lab, you will:
- Understand implicit and explicit dependencies
- Use `depends_on` to create explicit dependencies
- Learn about resource references
- Understand Terraform's dependency graph
- Handle circular dependencies

## Duration

Approximately 25 minutes

## Prerequisites

- Completed Labs 01-03
- Understanding of multiple resources

## Lab Steps

### Step 1: Create Lab Directory

```bash
mkdir lab-04-dependencies
cd lab-04-dependencies
```

### Step 2: Understanding Implicit Dependencies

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

# Step 1: Generate a random project ID
resource "random_id" "project" {
  byte_length = 4
}

# Step 2: Create project directory name file
# Implicit dependency: references random_id.project
resource "local_file" "project_info" {
  filename = "${path.module}/project-info.txt"
  content  = <<-EOF
    Project ID: ${random_id.project.hex}
    Project Name: project-${random_id.project.hex}
    Created: ${timestamp()}
  EOF
  file_permission = "0644"
}

# Step 3: Generate random password
resource "random_password" "db_password" {
  length  = 16
  special = true
}

# Step 4: Create database config
# Implicit dependencies: references both random_id and random_password
resource "local_file" "database_config" {
  filename = "${path.module}/database-config.txt"
  content  = <<-EOF
    Database Configuration
    ----------------------
    Project: project-${random_id.project.hex}
    DB Name: db_${random_id.project.hex}
    DB User: admin_${random_id.project.hex}
    DB Password: ${random_password.db_password.result}
    
    Connection String:
    postgresql://admin_${random_id.project.hex}:${random_password.db_password.result}@localhost/db_${random_id.project.hex}
  EOF
  file_permission = "0600"
}

# Step 5: Create application config
# Implicit dependency: references project_info (indirectly depends on random_id)
resource "local_file" "app_config" {
  filename = "${path.module}/app-config.json"
  content = jsonencode({
    project_id   = random_id.project.hex
    project_name = "project-${random_id.project.hex}"
    database = {
      name = "db_${random_id.project.hex}"
      user = "admin_${random_id.project.hex}"
    }
    info_file = local_file.project_info.filename
  })
  file_permission = "0644"
}
```

### Step 3: Visualize Dependencies

Initialize and create a dependency graph:

```bash
terraform init
terraform graph
```

**Windows:** Save to file and view:
```powershell
terraform graph | Out-File -Encoding utf8 graph.dot
```

**Linux/Mac:**
```bash
terraform graph > graph.dot
```

You can view this with Graphviz or online at [graphviz.org](https://dreampuf.github.io/GraphvizOnline/).

### Step 4: Apply and Observe Order

```bash
terraform apply
```

Notice the order in which resources are created. Terraform automatically determines the correct order based on dependencies.

### Step 5: Using Explicit Dependencies

Add to `main.tf`:

```hcl
# Create a deployment log
resource "local_file" "deployment_log" {
  filename = "${path.module}/deployment.log"
  content  = <<-EOF
    Deployment Log
    ==============
    Timestamp: ${timestamp()}
    Status: Deployment started
    
    Resources to be deployed:
    - Project Info
    - Database Config
    - Application Config
  EOF
  file_permission = "0644"
}

# Create deployment complete marker
# Explicit dependency: must wait for all other files to be created
resource "local_file" "deployment_complete" {
  filename = "${path.module}/DEPLOYMENT_COMPLETE.txt"
  content  = <<-EOF
    Deployment Complete!
    ====================
    Timestamp: ${timestamp()}
    Project ID: ${random_id.project.hex}
    
    All configuration files have been created:
    - ${local_file.project_info.filename}
    - ${local_file.database_config.filename}
    - ${local_file.app_config.filename}
    - ${local_file.deployment_log.filename}
  EOF
  file_permission = "0644"
  
  # Explicit dependencies ensure this is created last
  depends_on = [
    local_file.project_info,
    local_file.database_config,
    local_file.app_config,
    local_file.deployment_log
  ]
}
```

### Step 6: Apply with Explicit Dependencies

```bash
terraform apply
```

Notice that `deployment_complete` is created last, even though we could have referenced the filenames without `depends_on`.

### Step 7: Check the Dependency Graph Again

```bash
terraform graph
```

You'll see the explicit dependencies shown in the graph.

### Step 8: Create a Destroy-Time Dependency

Add to `main.tf`:

```hcl
# Backup file that should be destroyed first
resource "local_file" "backup" {
  filename        = "${path.module}/backup.txt"
  content         = "Backup of configuration"
  file_permission = "0644"
}

# Cleanup script - should be destroyed after backup
resource "local_file" "cleanup_script" {
  filename = "${path.module}/cleanup.sh"
  content  = <<-EOF
    #!/bin/bash
    echo "Cleaning up..."
    echo "Backup file was at: ${local_file.backup.filename}"
  EOF
  file_permission = "0755"
  
  depends_on = [local_file.backup]
}
```

### Step 9: Test Dependency Order on Destroy

```bash
terraform apply
terraform destroy
```

Notice the order of destruction is the reverse of creation.

### Step 10: Create Complex Dependencies

Create a new file `complex.tf`:

```hcl
# Simulate a multi-tier application

# Tier 1: Infrastructure
resource "random_id" "vpc" {
  byte_length = 4
}

resource "local_file" "vpc_config" {
  filename = "${path.module}/vpc-${random_id.vpc.hex}.txt"
  content  = "VPC ID: ${random_id.vpc.hex}"
}

# Tier 2: Database (depends on VPC)
resource "random_id" "database" {
  byte_length = 4
}

resource "local_file" "database_instance" {
  filename = "${path.module}/database-${random_id.database.hex}.txt"
  content  = <<-EOF
    Database ID: ${random_id.database.hex}
    VPC: ${random_id.vpc.hex}
  EOF
  
  depends_on = [local_file.vpc_config]
}

# Tier 3: Application (depends on Database)
resource "random_id" "app" {
  byte_length = 4
}

resource "local_file" "application" {
  filename = "${path.module}/app-${random_id.app.hex}.txt"
  content  = <<-EOF
    Application ID: ${random_id.app.hex}
    Database: ${random_id.database.hex}
    VPC: ${random_id.vpc.hex}
  EOF
  
  depends_on = [local_file.database_instance]
}

# Tier 4: Load Balancer (depends on Application)
resource "local_file" "load_balancer" {
  filename = "${path.module}/lb-config.txt"
  content  = <<-EOF
    Load Balancer Configuration
    ---------------------------
    Application: ${random_id.app.hex}
    Database: ${random_id.database.hex}
    VPC: ${random_id.vpc.hex}
    
    Creation Order:
    1. VPC: ${random_id.vpc.hex}
    2. Database: ${random_id.database.hex}
    3. Application: ${random_id.app.hex}
    4. Load Balancer (this file)
  EOF
  
  depends_on = [local_file.application]
}
```

### Step 11: Apply Complex Configuration

```bash
terraform apply
```

Observe the creation order following the dependency chain.

### Step 12: View Dependency Information

```bash
terraform state list
terraform state show local_file.load_balancer
```

### Step 13: Create Outputs

Create `outputs.tf`:

```hcl
output "creation_order" {
  description = "The order in which resources were created"
  value = {
    tier_1_vpc      = "VPC: ${random_id.vpc.hex}"
    tier_2_database = "Database: ${random_id.database.hex}"
    tier_3_app      = "Application: ${random_id.app.hex}"
    tier_4_lb       = "Load Balancer Config Created"
  }
}

output "project_id" {
  description = "Main project ID"
  value       = random_id.project.hex
}

output "all_config_files" {
  description = "All configuration files created"
  value = [
    local_file.project_info.filename,
    local_file.database_config.filename,
    local_file.app_config.filename,
    local_file.deployment_complete.filename
  ]
}
```

### Step 14: Clean Up

```bash
terraform destroy
```

Notice resources are destroyed in reverse order of their dependencies.

## Key Concepts Learned

### 1. Implicit Dependencies

Created automatically when one resource references another:

```hcl
resource "random_id" "example" {
  byte_length = 4
}

resource "local_file" "example" {
  content = random_id.example.hex  # Implicit dependency
}
```

### 2. Explicit Dependencies

Use `depends_on` when there's no direct reference but order matters:

```hcl
resource "local_file" "first" {
  # ...
}

resource "local_file" "second" {
  # ...
  depends_on = [local_file.first]
}
```

### 3. When to Use depends_on

- Resources must be created in order but don't reference each other
- Side effects or external dependencies not visible to Terraform
- Destroy-time ordering requirements
- Working around provider limitations

### 4. Dependency Graph

Terraform builds a directed acyclic graph (DAG) of all resources and their dependencies.

## Challenge Exercise

Create a configuration that simulates deploying a web application:

1. Create a "network" configuration (VPC)
2. Create a "security" configuration (depends on network)
3. Create a "database" configuration (depends on security)
4. Create "app servers" (depends on database)
5. Create a "load balancer" (depends on app servers)
6. Create a "monitoring" setup (depends on all above)
7. Create a final "deployment complete" marker

Use both implicit and explicit dependencies.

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

# 1. Network
resource "random_id" "network" {
  byte_length = 4
}

resource "local_file" "network_config" {
  filename = "${path.module}/01-network.txt"
  content  = "Network ID: ${random_id.network.hex}\nCIDR: 10.0.0.0/16"
}

# 2. Security (implicit dependency on network ID)
resource "local_file" "security_config" {
  filename = "${path.module}/02-security.txt"
  content  = "Security Group for Network: ${random_id.network.hex}\nRules: Allow 80, 443"
  depends_on = [local_file.network_config]
}

# 3. Database
resource "random_password" "db_pass" {
  length = 16
}

resource "local_file" "database_config" {
  filename = "${path.module}/03-database.txt"
  content  = "DB Password: ${random_password.db_pass.result}\nNetwork: ${random_id.network.hex}"
  depends_on = [local_file.security_config]
}

# 4. App Servers
resource "local_file" "app_servers" {
  count    = 3
  filename = "${path.module}/04-app-server-${count.index}.txt"
  content  = "App Server ${count.index}\nNetwork: ${random_id.network.hex}"
  depends_on = [local_file.database_config]
}

# 5. Load Balancer
resource "local_file" "load_balancer" {
  filename = "${path.module}/05-load-balancer.txt"
  content  = "LB for ${length(local_file.app_servers)} servers\nNetwork: ${random_id.network.hex}"
  depends_on = [local_file.app_servers]
}

# 6. Monitoring
resource "local_file" "monitoring" {
  filename = "${path.module}/06-monitoring.txt"
  content  = "Monitoring all resources in ${random_id.network.hex}"
  depends_on = [
    local_file.network_config,
    local_file.database_config,
    local_file.app_servers,
    local_file.load_balancer
  ]
}

# 7. Deployment Complete
resource "local_file" "complete" {
  filename = "${path.module}/DEPLOYMENT_COMPLETE.txt"
  content  = <<-EOF
    Deployment Complete!
    Network: ${random_id.network.hex}
    Timestamp: ${timestamp()}
    All resources deployed successfully.
  EOF
  depends_on = [local_file.monitoring]
}
```
</details>

## Common Pitfalls

### 1. Circular Dependencies

**Wrong:**
```hcl
resource "local_file" "a" {
  content = local_file.b.content
}

resource "local_file" "b" {
  content = local_file.a.content
}
```

Terraform will error: "Cycle: local_file.a, local_file.b"

### 2. Over-using depends_on

Prefer implicit dependencies (references) over explicit `depends_on` when possible.

### 3. Dependency on Entire Module

```hcl
depends_on = [module.vpc]  # Depends on entire module
```

## Troubleshooting

**Error: Cycle detected**
- Check for circular references
- Review your dependency chain

**Resources created in wrong order**
- Add explicit `depends_on` if needed
- Ensure proper references between resources

**Error: Invalid reference**
- Check resource names and attribute names
- Ensure resource exists before referencing

## Next Steps

Proceed to [Lab 05 - Data Sources](../lab-05-data-sources/README.md) to learn how to query existing infrastructure!

## Additional Resources

- [Terraform Resource Dependencies](https://www.terraform.io/docs/language/resources/behavior.html#resource-dependencies)
- [depends_on Meta-Argument](https://www.terraform.io/docs/language/meta-arguments/depends_on.html)
