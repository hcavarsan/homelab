#!/bin/sh
# Fails when `terraform validate` reports an error or a warning, such as a
# deprecated provider resource. Needs `terraform init -backend=false` first.
set -eu
cd "$(dirname "$0")/.."
out=$(terraform validate -no-color 2>&1) || { echo "$out"; exit 1; }
case "$out" in
  *Warning:*) echo "FAIL: terraform validate has warnings"; echo "$out"; exit 1 ;;
esac
echo "ok: terraform validate is clean"
