mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_data "aws_caller_identity" {
    defaults = { account_id = "111111111111" }
  }
  mock_data "aws_eks_addon_version" {
    defaults = { version = "v1.2.3-eksbuild.1" }
  }
}

variables {
  cluster_name       = "test-cluster"
  aws_region         = "eu-central-1"
  kubernetes_version = "1.37"
  cluster_role_arn   = "arn:aws:iam::111111111111:role/LabRole"
  node_role_arn      = "arn:aws:iam::111111111111:role/LabRole"
  vpc_id             = "vpc-00000000000000000"
  private_subnet_ids = ["subnet-00000000000000001", "subnet-00000000000000002"]
  admin_role_arns    = { administrator = "arn:aws:iam::111111111111:role/EksAdministrator" }
}

run "one_fixed_node_group_with_existing_roles" {
  command = plan

  assert {
    condition = aws_eks_node_group.general.node_group_name == "general" && alltrue([
      one(aws_eks_node_group.general.scaling_config).min_size == 1,
      one(aws_eks_node_group.general.scaling_config).max_size == 1,
      one(aws_eks_node_group.general.scaling_config).desired_size == 1,
      one(aws_eks_node_group.general.update_config).update_strategy == "MINIMAL",
    ])
    error_message = "The general node group must have min, max and desired capacity fixed at one node."
  }
  assert {
    condition     = aws_eks_node_group.general.instance_types == tolist(["t3.medium"]) && aws_eks_node_group.general.capacity_type == "ON_DEMAND"
    error_message = "The lab must use one on-demand t3.medium node by default."
  }
  assert {
    condition     = aws_eks_cluster.this.role_arn == var.cluster_role_arn && aws_eks_node_group.general.node_role_arn == var.node_role_arn && aws_eks_cluster.this.role_arn == aws_eks_node_group.general.node_role_arn
    error_message = "The cluster and node group must use the supplied existing LabRole."
  }
  assert {
    condition = alltrue([
      one(one(aws_launch_template.node.block_device_mappings).ebs).volume_type == "gp3",
      one(one(aws_launch_template.node.block_device_mappings).ebs).volume_size == 30,
      one(one(aws_launch_template.node.block_device_mappings).ebs).encrypted,
      one(one(aws_launch_template.node.block_device_mappings).ebs).delete_on_termination,
    ])
    error_message = "The node root disk must be an encrypted 30 GiB gp3 volume deleted on termination."
  }
  assert {
    condition = alltrue([
      one(aws_launch_template.node.metadata_options).http_endpoint == "enabled",
      one(aws_launch_template.node.metadata_options).http_tokens == "required",
      one(aws_launch_template.node.metadata_options).http_put_response_hop_limit == 1,
    ])
    error_message = "Nodes must require IMDSv2 and limit metadata responses to one network hop."
  }
  assert {
    condition     = toset(keys(aws_eks_addon.before_compute)) == toset(["vpc-cni", "kube-proxy"]) && aws_eks_addon.coredns.addon_name == "coredns" && !aws_eks_cluster.this.bootstrap_self_managed_addons
    error_message = "Only VPC CNI, kube-proxy and CoreDNS must be configured as managed cluster add-ons."
  }
}

run "public_api_without_ip_whitelist" {
  command = plan

  assert {
    condition     = one(aws_eks_cluster.this.vpc_config).endpoint_public_access && one(aws_eks_cluster.this.vpc_config).endpoint_private_access && toset(one(aws_eks_cluster.this.vpc_config).public_access_cidrs) == toset(["0.0.0.0/0"])
    error_message = "The lab API must allow public access without an IP whitelist and retain private access."
  }
  assert {
    condition     = one(aws_eks_cluster.this.access_config).authentication_mode == "API" && !one(aws_eks_cluster.this.access_config).bootstrap_cluster_creator_admin_permissions
    error_message = "The publicly reachable API must require IAM authentication through explicit EKS access entries."
  }
  assert {
    condition     = length(aws_eks_access_entry.administrator) == 1 && aws_eks_access_entry.administrator["administrator"].principal_arn == var.admin_role_arns["administrator"] && aws_eks_access_entry.administrator["administrator"].type == "STANDARD"
    error_message = "The supplied administrator role must have a standard EKS access entry."
  }
  assert {
    condition     = aws_eks_access_policy_association.administrator["administrator"].principal_arn == var.admin_role_arns["administrator"] && aws_eks_access_policy_association.administrator["administrator"].policy_arn == "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy" && one(aws_eks_access_policy_association.administrator["administrator"].access_scope).type == "cluster"
    error_message = "The administrator access entry must receive cluster-scoped EKS administrator permissions."
  }
}

run "reject_empty_node_group" {
  command = plan
  variables {
    node_group = { size = 0 }
  }
  expect_failures = [var.node_group]
}

run "private_api_without_public_cidrs" {
  command = plan
  variables {
    endpoint_public_access = false
    allowed_cidrs          = []
  }

  assert {
    condition     = !one(aws_eks_cluster.this.vpc_config).endpoint_public_access && one(aws_eks_cluster.this.vpc_config).endpoint_private_access && length(one(aws_eks_cluster.this.vpc_config).public_access_cidrs) == 0
    error_message = "Private-only API access must disable the public endpoint and accept an empty public CIDR list."
  }
}

run "reject_invalid_public_cidr" {
  command = plan
  variables {
    allowed_cidrs = ["not-a-cidr"]
  }
  expect_failures = [var.allowed_cidrs]
}
