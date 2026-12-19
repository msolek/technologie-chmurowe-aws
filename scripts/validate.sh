#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

for tool in terraform terragrunt; do
  command -v "$tool" >/dev/null || { printf 'Missing tool: %s\n' "$tool" >&2; exit 1; }
done

# Limit checks to source code, not downloaded modules or bootstrap working copies.
for directory in modules/vpc modules/eks modules/addons tests/manifests; do
  terraform fmt -check -recursive "$directory"
done
terragrunt hcl fmt --check --working-dir "$root/live"
terragrunt hcl validate --inputs --working-dir "$root/live"

for directory in modules/vpc modules/eks modules/addons tests/manifests; do
  terraform -chdir="$directory" init -backend=false -input=false -lockfile=readonly
  terraform -chdir="$directory" validate -no-color
  terraform -chdir="$directory" test -no-color
  if command -v tflint >/dev/null; then
    tflint --chdir="$directory" --config="$root/.tflint.hcl"
  fi
done

if command -v kubeconform >/dev/null; then
  kubeconform -strict -summary -kubernetes-version 1.37.0 "$root/k8s/2048.yaml"
else
  printf 'kubeconform not installed: skipping Kubernetes schema validation. Manifest wiring tests still run.\n' >&2
fi

# Check the actual generated providers for both accounts. Backend initialization
# is disabled, so this does not contact S3 or provision backend infrastructure.
terragrunt run --all --working-dir "$root/live" -- init -backend=false -input=false -lockfile=readonly
terragrunt run --all --working-dir "$root/live" --no-auto-init -- validate -no-color
