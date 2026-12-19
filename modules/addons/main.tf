resource "helm_release" "load_balancer_controller" {
  name       = "aws-load-balancer-controller"
  namespace  = "kube-system"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  version    = var.load_balancer_controller_chart_version
  atomic     = true
  timeout    = 600

  values = [yamlencode({
    clusterName  = var.cluster_name
    region       = var.aws_region
    vpcId        = var.vpc_id
    defaultTags  = var.tags
    replicaCount = 1
    # Only this infrastructure controller shares node networking to use the
    # existing LabRole. Ordinary game pods cannot reach IMDS with hop limit 1.
    hostNetwork    = true
    dnsPolicy      = "ClusterFirstWithHostNet"
    enableShield   = false
    enableWaf      = false
    enableWafv2    = false
    ingressClass   = "alb"
    serviceAccount = { create = true, name = "aws-load-balancer-controller" }
    resources = {
      requests = { cpu = "100m", memory = "128Mi" }
      limits   = { memory = "256Mi" }
    }
  })]
}
