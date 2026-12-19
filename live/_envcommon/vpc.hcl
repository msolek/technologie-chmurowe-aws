locals {
  cluster = read_terragrunt_config(find_in_parent_folders("cluster.hcl")).locals
  region  = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
}

terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules/vpc"
}

inputs = {
  availability_zones = local.region.availability_zones
  vpc_cidr           = local.cluster.vpc_cidr
  single_nat_gateway = local.cluster.single_nat_gateway
}
