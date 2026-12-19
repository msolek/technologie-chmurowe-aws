output "controller_release_name" {
  description = "Helm release providing the ALB Ingress controller."
  value       = helm_release.load_balancer_controller.name
}
