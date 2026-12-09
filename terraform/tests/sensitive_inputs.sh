#!/bin/sh
# Checks that secret inputs are redacted by terraform (shown as
# "(sensitive value)"), so local-exec commands and plan diffs that use them
# are suppressed. Runs offline against a copy of the module with a local
# backend; never touches the S3 backend, Proxmox or the cluster.
set -eu

module_dir=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cp -R "$module_dir"/*.tf "$module_dir"/templates "$work"/
printf 'terraform {\n  backend "local" {}\n}\n' > "$work/backend_override.tf"
cat > "$work/test.tfvars" <<'VARS'
proxmox          = { host = "pve.test", username = "root@pam", password = "proxmox-secret" }
cloudflare_token = "cloudflare-secret"
VARS

cd "$work"
terraform init -input=false >/dev/null

fail=0
for expr in var.proxmox var.proxmox.password var.cloudflare_token; do
  out=$(echo "$expr" | terraform console -var-file=test.tfvars 2>/dev/null)
  if [ "$out" != "(sensitive value)" ]; then
    echo "FAIL: $expr is not sensitive: $out"
    fail=1
  else
    echo "ok: $expr is sensitive"
  fi
done
exit $fail
