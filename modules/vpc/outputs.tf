output "private_subnet_ids" {
  description = "Private subnet IDs used by the control plane and nodes."
  value       = module.vpc.private_subnets
}

output "vpc_id" {
  description = "ID of the VPC created for this cluster."
  value       = module.vpc.vpc_id
}

