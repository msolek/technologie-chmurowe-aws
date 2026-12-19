variable "addon_versions" {
  description = "Optional pinned versions for the three EKS managed add-ons."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([for name, version in var.addon_versions :
      contains(["vpc-cni", "kube-proxy", "coredns"], name) &&
      can(regex("^v[0-9]+\\.[0-9]+\\.[0-9]+-eksbuild\\.[0-9]+$", version))
    ])
    error_message = "Use supported add-on names and versions such as v1.2.3-eksbuild.1."
  }
}

variable "admin_role_arns" {
  description = "Stable names mapped to IAM role ARNs granted administrator access to this cluster."
  type        = map(string)

  validation {
    condition     = length(var.admin_role_arns) > 0 && alltrue([for arn in values(var.admin_role_arns) : can(regex("^arn:aws:iam::[0-9]{12}:role/.+$", arn))])
    error_message = "Provide at least one IAM role ARN, not an STS assumed-role session ARN."
  }
}

variable "allowed_cidrs" {
  description = "IPv4 source CIDRs allowed to access the public Kubernetes API."
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition = (!var.endpoint_public_access || length(var.allowed_cidrs) > 0) && alltrue([
      for cidr in var.allowed_cidrs : can(cidrnetmask(cidr))
    ])
    error_message = "Public access requires at least one valid IPv4 CIDR. Use 0.0.0.0/0 for access without an IP whitelist."
  }
}

variable "aws_region" {
  description = "AWS region of the cluster."
  type        = string
}

variable "cluster_role_arn" {
  description = "Existing IAM role trusted by EKS; AWS Academy supplies LabRole."
  type        = string
}

variable "node_role_arn" {
  description = "Existing EC2 role with EKS, CNI, ECR and controller permissions."
  type        = string
}

variable "cluster_name" {
  description = "Unique name in this account and region; kept short for IAM resource names."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,29}$", var.cluster_name))
    error_message = "Use 1-30 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "endpoint_public_access" {
  description = "Enable the public IAM-authenticated API endpoint; false requires connectivity to the VPC."
  type        = bool
  default     = true
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version in standard support."
  type        = string

  validation {
    condition     = can(regex("^1\\.[0-9]+$", var.kubernetes_version))
    error_message = "Use a Kubernetes minor version such as 1.37."
  }
}

variable "node_ami_release_version" {
  description = "Optional AL2023 EKS AMI release pin. Null lets EKS choose its default release."
  type        = string
  default     = null
}

variable "node_group" {
  description = "Settings for the only node group. t3.medium and t3a.medium have 2 vCPU and 4 GiB RAM."
  type = object({
    instance_type = optional(string, "t3.medium")
    size          = optional(number, 1)
    disk_size     = optional(number, 30)
  })
  default  = {}
  nullable = false

  validation {
    condition = (contains(["t3.medium", "t3a.medium"], var.node_group.instance_type) &&
      var.node_group.size >= 1 &&
      var.node_group.disk_size >= 20 && alltrue([
        for value in [var.node_group.size, var.node_group.disk_size] : floor(value) == value
    ]))
    error_message = "Use t3.medium or t3a.medium, a positive integer node count and an integer disk size of at least 20 GiB."
  }
}

variable "private_subnet_ids" {
  description = "Private subnets in at least two availability zones."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "Provide private subnet IDs from at least two AZs."
  }
}

variable "tags" {
  description = "Tags applied to cluster resources."
  type        = map(string)
  default     = {}
}

variable "vpc_id" {
  description = "VPC ID from the vpc unit in the same cluster directory."
  type        = string
}
