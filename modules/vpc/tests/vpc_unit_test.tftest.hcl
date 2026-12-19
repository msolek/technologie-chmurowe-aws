mock_provider "aws" {}

variables {
  cluster_name       = "test-cluster"
  aws_region         = "eu-central-1"
  availability_zones = ["eu-central-1a", "eu-central-1b"]
  vpc_cidr           = "10.10.0.0/16"
}

run "private_subnets_and_s3_endpoint" {
  command = plan

  assert {
    condition     = length(module.vpc.private_subnets) == 2
    error_message = "The cluster requires two private subnets."
  }
  assert {
    condition     = aws_vpc_endpoint.s3.vpc_endpoint_type == "Gateway"
    error_message = "S3 traffic must use a gateway endpoint."
  }
}

run "reject_public_network" {
  command = plan
  variables {
    vpc_cidr = "8.8.0.0/16"
  }
  expect_failures = [var.vpc_cidr]
}

run "reject_single_az" {
  command = plan
  variables {
    availability_zones = ["eu-central-1a"]
  }
  expect_failures = [var.availability_zones]
}

