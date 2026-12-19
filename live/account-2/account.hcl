locals {
  account_name     = "account-2"
  account_id       = "222222222222" # Replace with your account ID.
  aws_profile      = "aws-account-2"
  cluster_role_arn = "arn:aws:iam::222222222222:role/EksClusterRole"
  node_role_arn    = "arn:aws:iam::222222222222:role/EksNodeRole"
  admin_role_arns = {
    administrator = "arn:aws:iam::222222222222:role/EksAdministrator"
  }
}

