# Terraform Beginner Labs - SRC M1 - ESIG 2026

Welcome to the Terraform Labs! This repository contains 10 hands-on labs designed to teach you Terraform fundamentals from the ground up.

## Prerequisites

Before starting these labs, ensure you have the following installed:

### 1. Terraform Installation

**Windows:**
```powershell
# Using Chocolatey
choco install terraform

# Or download manually from https://www.terraform.io/downloads
```

**macOS:**
```bash
# Using Homebrew
brew tap hashicorp/tap
brew install hashicorp/tap/terraform
```

**Linux:**
```bash
# Ubuntu/Debian
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform
```

**Verify Installation:**
```bash
terraform --version
```

### 2. Text Editor / IDE

- **VS Code** (Recommended) with HashiCorp Terraform extension
- Or any text editor of your choice

### 3. Basic Requirements

- Command line/terminal access
- Basic understanding of infrastructure concepts
- Git (optional, for version control)

### 4. Cloud Provider Account (for later labs)

While the first few labs use local providers, you may want to set up one of these for advanced labs:
- AWS Free Tier account
- Azure Free account
- Google Cloud Platform Free Tier

## Lab Structure

Each lab is contained in its own directory with:
- `README.md` - Lab instructions and objectives
- `main.tf` - Starter or solution Terraform configuration
- Additional `.tf` files as needed

## Labs Overview

| Lab | Topic | Difficulty | Duration |
|-----|-------|------------|----------|
| [Lab 01](lab-01-hello-terraform/README.md) | Hello Terraform - First Resource | Beginner | 15 min |
| [Lab 02](lab-02-variables-outputs/README.md) | Variables and Outputs | Beginner | 20 min |
| [Lab 03](lab-03-multiple-resources/README.md) | Multiple Resources | Beginner | 25 min |
| [Lab 04](lab-04-dependencies/README.md) | Resource Dependencies | Beginner | 25 min |
| [Lab 05](lab-05-data-sources/README.md) | Data Sources | Beginner | 30 min |
| [Lab 06](lab-06-state/README.md) | Terraform State Management | Beginner | 30 min |
| [Lab 07](lab-07-modules/README.md) | Introduction to Modules | Beginner | 35 min |
| [Lab 08](lab-08-count-foreach/README.md) | Count and For_Each | Beginner | 30 min |
| [Lab 09](lab-09-conditionals/README.md) | Conditional Expressions | Beginner | 30 min |
| [Lab 10](lab-10-provisioners/README.md) | Provisioners and Connections | Beginner | 35 min |

## Getting Started

1. Clone or download this repository
2. Verify all prerequisites are installed
3. Start with Lab 01 and progress sequentially
4. Each lab builds on concepts from previous labs

## Important Terraform Commands

You'll use these commands throughout the labs:

```bash
# Initialize Terraform working directory
terraform init

# Validate configuration files
terraform validate

# Preview changes before applying
terraform plan

# Apply changes to create/update infrastructure
terraform apply

# Destroy infrastructure
terraform destroy

# Format code to canonical style
terraform fmt

# Show current state or output values
terraform show
terraform output
```

## Learning Tips

1. **Type the code yourself** - Don't just copy/paste, typing helps retention
2. **Read error messages carefully** - Terraform provides detailed error information
3. **Experiment** - Try modifying values and see what happens
4. **Use `terraform plan`** - Always preview changes before applying
5. **Clean up** - Run `terraform destroy` after each lab to avoid conflicts

## Additional Resources

- [Terraform Documentation](https://www.terraform.io/docs)
- [Terraform Registry](https://registry.terraform.io/)
- [HashiCorp Learn](https://learn.hashicorp.com/terraform)
- [Terraform Best Practices](https://www.terraform-best-practices.com/)

## Troubleshooting

### Common Issues

**Issue: Terraform command not found**
- Solution: Ensure Terraform is installed and added to your PATH

**Issue: Provider plugin errors**
- Solution: Run `terraform init` to download required providers

**Issue: State file locked**
- Solution: Ensure no other Terraform process is running

**Issue: Permission denied errors**
- Solution: Check file/directory permissions and run as appropriate user

## Support

If you encounter issues:
1. Read the error message carefully
2. Check the lab's README for specific troubleshooting
3. Review Terraform documentation
4. Ask your instructor for help

## 👨‍🏫 Credits

Course Author: Dr. Amine SOUMIAA  
Program: Master SRC (M1)
Institution: ESGI – École Supérieure de Génie Informatique  
Website: https://www.esgi.fr/  

© 2026 – All rights reserved for academic use.

---

**Happy Learning! 🚀**
