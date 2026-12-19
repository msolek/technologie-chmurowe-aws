locals {
  account          = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
  region           = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
  cluster          = read_terragrunt_config(find_in_parent_folders("cluster.hcl")).locals
  local_state_path = "${dirname(find_in_parent_folders("root.hcl"))}/../.state/${path_relative_to_include("root")}/terraform.tfstate"
  tags = {
    Project   = "technologie-chmury"
    ManagedBy = "Terragrunt"
    Account   = local.account.account_name
    Cluster   = local.cluster.cluster_name
  }
}

terraform_version_constraint  = ">= 1.14, < 2.0"
terragrunt_version_constraint = ">= 1.0, < 2.0"
terraform_binary              = "terraform"

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
    provider "aws" {
      region              = ${jsonencode(local.region.aws_region)}
      profile             = ${jsonencode(local.account.aws_profile)}
      allowed_account_ids = ${jsonencode([local.account.account_id])}
      default_tags {
        tags = ${jsonencode(local.tags)}
      }
    }
  EOF
}

generate "backend" {
  path      = "backend.tf"
  if_exists = "overwrite_terragrunt"
  # Separate local state for each account, region, cluster and unit.
  contents = <<-LOCAL
    terraform {
      backend "local" {
        path = ${jsonencode(local.local_state_path)}
      }
    }
  LOCAL
}

# Only shared module inputs are inherited. Account secrets and configuration
# objects are not blindly passed as Terraform variables.
inputs = {
  aws_region   = local.region.aws_region
  cluster_name = local.cluster.cluster_name
  tags         = local.tags
}
