#!/bin/sh
# Checks that the secret inputs are redacted by Terraform: evaluates them
# with `terraform console` against a copy of variables.tf and fails when
# the clear-text value shows up.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
# resolve terraform from the module dir: a mise shim needs the pinned
# version from terraform/.mise.toml, which the temp dir below doesn't see
tf=$(cd "$here" && { mise which terraform 2>/dev/null || command -v terraform; })
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp "$here/variables.tf" "$tmp/"
cd "$tmp"
cat > test.tfvars <<'EOF'
proxmox = {
  host     = "pve.example"
  username = "root@pam"
  password = "s3cret-pass"
}
cloudflare_token = "s3cret-token"
EOF
fail=0
for expr in var.proxmox var.proxmox.password var.cloudflare_token; do
  out=$(echo "$expr" | "$tf" console -var-file=test.tfvars 2>&1 || true)
  case "$out" in
    *s3cret*) echo "FAIL: $expr printed in clear text: $out"; fail=1 ;;
    *"(sensitive value)"*) echo "ok: $expr is sensitive" ;;
    *) echo "FAIL: $expr: unexpected output: $out"; fail=1 ;;
  esac
done
# cluster_name feeds for_each keys and must stay non-sensitive
out=$(echo 'var.kubernetes.cluster_name' | "$tf" console -var-file=test.tfvars 2>&1 || true)
[ "$out" = '"lab"' ] || { echo "FAIL: kubernetes.cluster_name: $out"; fail=1; }
exit $fail
