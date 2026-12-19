locals {
  cluster_name       = "chmury-a1-dev"
  vpc_cidr           = "10.10.0.0/16"
  single_nat_gateway = true

  kubernetes_version       = "1.37"
  node_ami_release_version = null
  addon_versions           = {}
  endpoint_public_access   = true
  allowed_cidrs            = ["0.0.0.0/0"] # Public API, still authenticated with IAM.
  node_group = {
    instance_type = "t3.medium"
    size          = 1
    disk_size     = 30
  }

  load_balancer_controller_chart_version = "3.7.0"
}

