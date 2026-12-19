# Provider-free tests of the actual YAML used by kubectl apply.
locals {
  documents = [for document in split("\n---\n", trimspace(file("${path.module}/../../k8s/2048.yaml"))) : yamldecode(document)]
  resources = { for document in local.documents : document.kind => document }
}

output "resources" {
  description = "Parsed 2048 resources for local manifest tests."
  value       = local.resources
}
