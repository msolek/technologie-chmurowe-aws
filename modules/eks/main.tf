data "aws_partition" "current" {}
data "aws_caller_identity" "current" {}

locals {
  before_compute_addons = toset(["vpc-cni", "kube-proxy"])
}

# AWS Academy supplies existing EKS/EC2 roles. No IAM roles are created and no
# lookup of the protected voclabs IAM role is needed by these EKS resources.
resource "aws_cloudwatch_log_group" "cluster" {
  region            = var.aws_region
  name              = "/aws/eks/${var.cluster_name}/cluster"
  retention_in_days = 7
  tags              = var.tags
}

resource "aws_eks_cluster" "this" {
  region                        = var.aws_region
  name                          = var.cluster_name
  role_arn                      = var.cluster_role_arn
  version                       = var.kubernetes_version
  bootstrap_self_managed_addons = false
  enabled_cluster_log_types     = ["api", "audit", "authenticator"]

  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = false
  }
  vpc_config {
    subnet_ids              = var.private_subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = var.endpoint_public_access
    public_access_cidrs     = var.allowed_cidrs
  }
  upgrade_policy {
    support_type = "STANDARD"
  }
  lifecycle {
    precondition {
      condition     = split(":", var.cluster_role_arn)[4] == data.aws_caller_identity.current.account_id && split(":", var.node_role_arn)[4] == data.aws_caller_identity.current.account_id
      error_message = "EKS and node roles must belong to the current AWS account."
    }
  }
  tags       = var.tags
  depends_on = [aws_cloudwatch_log_group.cluster]
}

resource "aws_eks_access_entry" "administrator" {
  for_each      = var.admin_role_arns
  region        = var.aws_region
  cluster_name  = aws_eks_cluster.this.name
  principal_arn = each.value
  type          = "STANDARD"
  tags          = var.tags
}

resource "aws_eks_access_policy_association" "administrator" {
  for_each      = var.admin_role_arns
  region        = var.aws_region
  cluster_name  = aws_eks_cluster.this.name
  principal_arn = aws_eks_access_entry.administrator[each.key].principal_arn
  policy_arn    = "arn:${data.aws_partition.current.partition}:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
  access_scope {
    type = "cluster"
  }
}

data "aws_eks_addon_version" "this" {
  for_each           = toset(["vpc-cni", "kube-proxy", "coredns"])
  region             = var.aws_region
  addon_name         = each.key
  kubernetes_version = var.kubernetes_version
  most_recent        = false
}

resource "aws_eks_addon" "before_compute" {
  for_each                    = local.before_compute_addons
  region                      = var.aws_region
  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = each.key
  addon_version               = lookup(var.addon_versions, each.key, data.aws_eks_addon_version.this[each.key].version)
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "PRESERVE"
  tags                        = var.tags
}

resource "aws_launch_template" "node" {
  region                 = var.aws_region
  name_prefix            = "${var.cluster_name}-node-"
  vpc_security_group_ids = [aws_eks_cluster.this.vpc_config[0].cluster_security_group_id]
  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size           = var.node_group.disk_size
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }
  credit_specification {
    cpu_credits = "standard"
  }
  tags = var.tags
}

resource "aws_eks_node_group" "general" {
  region          = var.aws_region
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "general"
  node_role_arn   = var.node_role_arn
  subnet_ids      = var.private_subnet_ids
  instance_types  = [var.node_group.instance_type]
  ami_type        = "AL2023_x86_64_STANDARD"
  capacity_type   = "ON_DEMAND"
  version         = var.kubernetes_version
  release_version = var.node_ami_release_version
  launch_template {
    id      = aws_launch_template.node.id
    version = aws_launch_template.node.latest_version
  }
  scaling_config {
    min_size     = var.node_group.size
    max_size     = var.node_group.size
    desired_size = var.node_group.size
  }
  update_config {
    max_unavailable = 1
    update_strategy = "MINIMAL"
  }
  labels     = { pool = "general" }
  tags       = var.tags
  depends_on = [aws_eks_addon.before_compute, aws_eks_access_policy_association.administrator]
}

resource "aws_eks_addon" "coredns" {
  region                      = var.aws_region
  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = "coredns"
  addon_version               = lookup(var.addon_versions, "coredns", data.aws_eks_addon_version.this["coredns"].version)
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "PRESERVE"
  tags                        = var.tags
  depends_on                  = [aws_eks_node_group.general]
}
