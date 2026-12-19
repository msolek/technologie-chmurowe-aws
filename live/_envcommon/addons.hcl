locals {
  cluster = read_terragrunt_config(find_in_parent_folders("cluster.hcl")).locals
  account = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
  region  = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
  exec_args = [
    "eks", "get-token", "--cluster-name", local.cluster.cluster_name,
    "--region", local.region.aws_region, "--profile", local.account.aws_profile,
  ]
}

terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules/addons"
}

dependency "eks" {
  config_path                             = "../eks"
  skip_outputs                            = contains(["init", "validate"], get_terraform_command())
  mock_outputs_allowed_terraform_commands = ["init", "validate"]
  mock_outputs = {
    cluster_name = local.cluster.cluster_name
    vpc_id       = "vpc-00000000000000000"
  }
}

generate "kubernetes_provider" {
  path      = "kubernetes-provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
    data "aws_eks_cluster" "this" {
      name = var.cluster_name
    }
    provider "helm" {
      kubernetes = {
        host                   = data.aws_eks_cluster.this.endpoint
        cluster_ca_certificate = base64decode(data.aws_eks_cluster.this.certificate_authority[0].data)
        exec = {
          api_version = "client.authentication.k8s.io/v1beta1"
          command     = "aws"
          args        = ${jsonencode(local.exec_args)}
        }
      }
    }
  EOF
}

inputs = {
  cluster_name                           = dependency.eks.outputs.cluster_name
  vpc_id                                 = dependency.eks.outputs.vpc_id
  load_balancer_controller_chart_version = local.cluster.load_balancer_controller_chart_version
}
