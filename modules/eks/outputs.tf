output "cluster_name" {
  description = "Cluster name for the addons unit and kubectl configuration."
  value       = aws_eks_cluster.this.name
}

output "node_security_group_id" {
  description = "Shared EKS cluster security group attached to worker nodes."
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "vpc_id" {
  description = "VPC ID passed to the AWS Load Balancer Controller."
  value       = var.vpc_id
}
