variable "availability_zones" {
  description = "Two or three availability zones in the selected AWS region."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2 && length(var.availability_zones) <= 3 && length(distinct(var.availability_zones)) == length(var.availability_zones)
    error_message = "Provide two or three distinct availability zones."
  }
}

variable "aws_region" {
  description = "Region for the S3 gateway endpoint."
  type        = string
}

variable "cluster_name" {
  description = "Unique cluster name, also used for network resource names."
  type        = string
}

variable "single_nat_gateway" {
  description = "Use one NAT gateway for a lab; false creates one gateway per AZ."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags for network resources."
  type        = map(string)
  default     = {}
}

variable "vpc_cidr" {
  description = "Aligned private IPv4 /16 network; subnets are derived as /24 networks."
  type        = string

  validation {
    condition = can(cidrnetmask(var.vpc_cidr)) && try(
      cidrnetmask(var.vpc_cidr) == "255.255.0.0" &&
      split("/", var.vpc_cidr)[0] == cidrhost(var.vpc_cidr, 0) &&
      (startswith(var.vpc_cidr, "10.") || startswith(var.vpc_cidr, "192.168.") ||
      (split(".", var.vpc_cidr)[0] == "172" && tonumber(split(".", var.vpc_cidr)[1]) >= 16 && tonumber(split(".", var.vpc_cidr)[1]) <= 31)),
      false
    )
    error_message = "vpc_cidr must be an aligned RFC1918 IPv4 /16 network."
  }
}

