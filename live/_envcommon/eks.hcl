locals {
  cluster = read_terragrunt_config(find_in_parent_folders("cluster.hcl")).locals
  account = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
}

terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules/eks"
}

dependency "vpc" {
  config_path = "../vpc"
  # Offline validation only. Plans and applies must use real dependency state.
  skip_outputs                            = contains(["init", "validate"], get_terraform_command())
  mock_outputs_allowed_terraform_commands = ["init", "validate"]
  mock_outputs = {
    vpc_id             = "vpc-00000000000000000"
    private_subnet_ids = ["subnet-00000000000000001", "subnet-00000000000000002"]
  }
}

inputs = {
  vpc_id                   = dependency.vpc.outputs.vpc_id
  private_subnet_ids       = dependency.vpc.outputs.private_subnet_ids
  admin_role_arns          = local.account.admin_role_arns
  cluster_role_arn         = local.account.cluster_role_arn
  node_role_arn            = local.account.node_role_arn
  allowed_cidrs            = local.cluster.allowed_cidrs
  endpoint_public_access   = local.cluster.endpoint_public_access
  kubernetes_version       = local.cluster.kubernetes_version
  node_group               = local.cluster.node_group
  node_ami_release_version = local.cluster.node_ami_release_version
  addon_versions           = local.cluster.addon_versions
}
