variable "aws_region" {
  description = "AWS region passed explicitly to the load balancer controller."
  type        = string
}

variable "cluster_name" {
  description = "Name of the existing EKS cluster from the eks unit."
  type        = string
}

variable "load_balancer_controller_chart_version" {
  description = "Pinned AWS Load Balancer Controller Helm chart version."
  type        = string
  default     = "3.7.0"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.load_balancer_controller_chart_version))
    error_message = "Provide a chart version such as 3.7.0."
  }
}

variable "tags" {
  description = "Default tags for AWS resources managed by the ALB controller."
  type        = map(string)
  default     = {}
}

variable "vpc_id" {
  description = "VPC ID from the eks unit; the controller does not need EC2 metadata discovery."
  type        = string
}
