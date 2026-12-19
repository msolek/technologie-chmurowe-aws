run "game_and_service_wiring" {
  command = plan
  assert {
    condition     = length(output.resources) == 4 && output.resources.Namespace.metadata.name == "game-2048"
    error_message = "The manifest must contain Namespace, Deployment, Service and Ingress."
  }
  assert {
    condition     = output.resources.Deployment.spec.selector.matchLabels == output.resources.Deployment.spec.template.metadata.labels && output.resources.Service.spec.selector == output.resources.Deployment.spec.template.metadata.labels
    error_message = "Deployment and Service selectors must match the game pods."
  }
  assert {
    condition     = output.resources.Service.spec.type == "ClusterIP" && output.resources.Service.spec.ports[0].targetPort == output.resources.Deployment.spec.template.spec.containers[0].ports[0].name
    error_message = "The Service must route to the game HTTP port without creating an NLB."
  }
  assert {
    condition     = alltrue([for name in ["Deployment", "Service", "Ingress"] : output.resources[name].metadata.namespace == "game-2048"])
    error_message = "All game resources must use the game-2048 namespace."
  }
}

run "public_alb_without_custom_domain" {
  command = plan
  assert {
    condition     = output.resources.Ingress.spec.ingressClassName == "alb" && output.resources.Ingress.metadata.annotations["alb.ingress.kubernetes.io/scheme"] == "internet-facing" && output.resources.Ingress.metadata.annotations["alb.ingress.kubernetes.io/target-type"] == "ip"
    error_message = "Ingress must use a public ALB with direct pod IP targets."
  }
  assert {
    condition     = alltrue([for rule in output.resources.Ingress.spec.rules : !contains(keys(rule), "host")]) && !contains(keys(output.resources.Ingress.spec), "tls")
    error_message = "The demo must work on the generated ALB hostname without a domain or certificate."
  }
  assert {
    condition     = jsondecode(output.resources.Ingress.metadata.annotations["alb.ingress.kubernetes.io/listen-ports"])[0].HTTP == 80 && output.resources.Ingress.spec.rules[0].http.paths[0].backend.service.name == output.resources.Service.metadata.name
    error_message = "The HTTP listener must route to service-2048."
  }
  assert {
    condition     = strcontains(output.resources.Ingress.metadata.annotations["alb.ingress.kubernetes.io/tags"], "Application=game-2048")
    error_message = "The ALB tag used by the AWS CLI lookup must be present."
  }
}

run "small_stateless_game" {
  command = plan
  assert {
    condition     = output.resources.Deployment.spec.replicas == 2 && !output.resources.Deployment.spec.template.spec.automountServiceAccountToken
    error_message = "The game needs two replicas and no Kubernetes API credentials."
  }
  assert {
    condition     = output.resources.Deployment.spec.template.spec.containers[0].resources.requests.memory == "64Mi" && output.resources.Deployment.spec.template.spec.containers[0].readinessProbe.httpGet.path == "/"
    error_message = "The game must have resource requests and an HTTP readiness probe."
  }
}
