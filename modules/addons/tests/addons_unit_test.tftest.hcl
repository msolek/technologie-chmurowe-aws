mock_provider "helm" {}

variables {
  aws_region   = "eu-central-1"
  cluster_name = "test-cluster"
  vpc_id       = "vpc-00000000000000000"
}

run "load_balancer_controller_with_node_credentials" {
  command = plan

  assert {
    condition     = yamldecode(helm_release.load_balancer_controller.values[0]).serviceAccount.create && yamldecode(helm_release.load_balancer_controller.values[0]).serviceAccount.name == "aws-load-balancer-controller"
    error_message = "The chart must create the controller's service account."
  }
  assert {
    condition     = yamldecode(helm_release.load_balancer_controller.values[0]).hostNetwork && yamldecode(helm_release.load_balancer_controller.values[0]).dnsPolicy == "ClusterFirstWithHostNet"
    error_message = "The controller must use host networking for node IAM credentials and preserve cluster DNS."
  }
  assert {
    condition     = yamldecode(helm_release.load_balancer_controller.values[0]).region == var.aws_region && yamldecode(helm_release.load_balancer_controller.values[0]).vpcId == var.vpc_id
    error_message = "Region and VPC ID must be explicit instead of relying on metadata discovery."
  }
  assert {
    condition     = yamldecode(helm_release.load_balancer_controller.values[0]).clusterName == var.cluster_name && yamldecode(helm_release.load_balancer_controller.values[0]).replicaCount == 1
    error_message = "One controller replica must target the supplied cluster."
  }
  assert {
    condition     = !contains(keys(yamldecode(helm_release.load_balancer_controller.values[0]).serviceAccount), "annotations")
    error_message = "Node IAM credentials must not require an IRSA role annotation."
  }
  assert {
    condition     = helm_release.load_balancer_controller.version == "3.7.0"
    error_message = "The controller chart must be pinned."
  }
}

run "reject_unpinned_chart_version" {
  command = plan
  variables {
    load_balancer_controller_chart_version = "latest"
  }
  expect_failures = [var.load_balancer_controller_chart_version]
}
