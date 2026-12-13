#!/bin/sh
# Checks that secret inputs have no default: `terraform plan` on a copy
# of variables.tf (no backend, no resources) with no value set must fail
# with a missing-variable error instead of using a dummy value.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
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
EOF
out=$("$tf" plan -input=false -no-color -var-file=test.tfvars 2>&1) && {
  echo "FAIL: cloudflare_token has a default: $out"
  exit 1
}
case "$out" in
  *"No value for required variable"*) echo "ok: cloudflare_token is required" ;;
  *) echo "FAIL: unexpected output: $out"; exit 1 ;;
esac
