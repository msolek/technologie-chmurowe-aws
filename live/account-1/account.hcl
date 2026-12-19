locals {
  account_name     = "account-1"
  account_id       = "637423629994"
  aws_profile      = "aws-wsiz-labs"
  cluster_role_arn = "arn:aws:iam::637423629994:role/LabRole"
  node_role_arn    = "arn:aws:iam::637423629994:role/LabRole"
  admin_role_arns = {
    administrator = "arn:aws:iam::637423629994:role/voclabs"
  }
}

