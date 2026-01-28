# Lab 01: Hello Terraform - Your First Resource

## Objective

In this lab, you will:
- Create your first Terraform configuration file
- Initialize a Terraform working directory
- Create a simple local file resource
- Apply your configuration
- Understand the basic Terraform workflow

## Duration

Approximately 15 minutes

## Prerequisites

- Terraform installed and available in PATH
- Text editor or VS Code
- Basic command line knowledge

## Lab Steps

### Step 1: Create Lab Directory

Create a new directory for this lab and navigate to it:

```bash
mkdir lab-01-hello-terraform
cd lab-01-hello-terraform
```

### Step 2: Create Your First Terraform File

Create a file named `main.tf` with the following content:

```hcl
# This is your first Terraform configuration
# It creates a simple text file on your local machine

terraform {
  required_version = ">= 1.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

resource "local_file" "welcome" {
  filename = "${path.module}/welcome.txt"
  content  = "Hello, Terraform! Welcome to Infrastructure as Code."
}
```

### Step 3: Initialize Terraform

Initialize your Terraform working directory. This downloads the required provider plugins:

```bash
terraform init
```

**Expected Output:**
- Terraform will download the local provider
- You'll see "Terraform has been successfully initialized!"

### Step 4: Validate Configuration

Check if your configuration is syntactically valid:

```bash
terraform validate
```

**Expected Output:**
```
Success! The configuration is valid.
```

### Step 5: Preview Changes

See what Terraform plans to do:

```bash
terraform plan
```

**Expected Output:**
- Terraform will show that it plans to create 1 resource
- You'll see details about the `local_file.welcome` resource

### Step 6: Apply Configuration

Create the resource:

```bash
terraform apply
```

Type `yes` when prompted to confirm.

**Expected Output:**
- Terraform will create the file
- You'll see "Apply complete! Resources: 1 added, 0 changed, 0 destroyed."

### Step 7: Verify the Result

Check that the file was created:

**Windows:**
```powershell
Get-Content welcome.txt
```

**Linux/Mac:**
```bash
cat welcome.txt
```

You should see: `Hello, Terraform! Welcome to Infrastructure as Code.`

### Step 8: Inspect State

View the current state:

```bash
terraform show
```

This displays the current state of your infrastructure.

### Step 9: Modify the Resource

Update the `main.tf` file to change the content:

```hcl
resource "local_file" "welcome" {
  filename = "${path.module}/welcome.txt"
  content  = "Hello, Terraform! This content has been updated."
}
```

Run `terraform plan` to see the planned changes, then `terraform apply` to update the file.

### Step 10: Clean Up

Destroy the resources you created:

```bash
terraform destroy
```

Type `yes` when prompted.

**Expected Output:**
- The `welcome.txt` file will be deleted
- You'll see "Destroy complete! Resources: 1 destroyed."

## Key Concepts Learned

1. **Terraform Configuration Files (.tf)**: Files written in HCL (HashiCorp Configuration Language)
2. **Resources**: The most important element in Terraform - they describe infrastructure objects
3. **Providers**: Plugins that allow Terraform to interact with cloud platforms, SaaS providers, and APIs
4. **Terraform Workflow**:
   - `init` - Initialize working directory
   - `validate` - Check configuration syntax
   - `plan` - Preview changes
   - `apply` - Create/update resources
   - `destroy` - Remove resources

## Resource Block Syntax

```hcl
resource "PROVIDER_TYPE" "LOCAL_NAME" {
  argument1 = value1
  argument2 = value2
}
```

- `PROVIDER_TYPE`: The provider and resource type (e.g., `local_file`)
- `LOCAL_NAME`: A name you choose to reference this resource
- Arguments: Configuration specific to the resource type

## Terraform State

After running `terraform apply`, notice the following files were created:
- `terraform.tfstate` - Contains the current state of your infrastructure
- `.terraform.lock.hcl` - Lock file for provider versions
- `.terraform/` directory - Contains provider plugins

**Important:** Never manually edit `terraform.tfstate`!

## Challenge Exercise

Try creating additional files with different content. Create a `main.tf` that creates three different text files:
1. `greeting.txt` with a greeting message
2. `info.txt` with your name and the current date
3. `goodbye.txt` with a farewell message

<details>
<summary>Solution (click to expand)</summary>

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

resource "local_file" "greeting" {
  filename = "${path.module}/greeting.txt"
  content  = "Welcome to Terraform Labs!"
}

resource "local_file" "info" {
  filename = "${path.module}/info.txt"
  content  = "Student: Your Name\nDate: January 28, 2026"
}

resource "local_file" "goodbye" {
  filename = "${path.module}/goodbye.txt"
  content  = "Great job completing Lab 01!"
}
```
</details>

## Troubleshooting

**Error: Terraform not found**
- Ensure Terraform is installed and in your PATH

**Error: Permission denied**
- Check directory permissions
- Ensure you have write access to the current directory

**State file locked**
- Wait for any running Terraform operations to complete
- Delete `.terraform.tfstate.lock.info` if stuck (use with caution)

## Next Steps

Proceed to [Lab 02 - Variables and Outputs](../lab-02-variables-outputs/README.md) to learn how to make your configurations more flexible and reusable!

## Additional Resources

- [Terraform Local Provider Documentation](https://registry.terraform.io/providers/hashicorp/local/latest/docs)
- [Terraform Configuration Language](https://www.terraform.io/docs/language/index.html)
