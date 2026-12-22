#!/usr/bin/env bash
# Check local tools and AWS access before deploying.
. "$(dirname "$0")/lib.sh"

info "Tools"
for t in aws terraform jq; do
  if command -v "$t" >/dev/null; then pass "$t found"; else fail "$t not installed"; fi
done
command -v session-manager-plugin >/dev/null && pass "session-manager-plugin found" \
  || fail "session-manager-plugin missing: needed to open a shell or a tunnel to the server"
tfv=$(terraform version -json 2>/dev/null | jq -r '.terraform_version' || echo 0)
[ "$(printf '%s\n1.6.0\n' "$tfv" | sort -V | head -1)" = "1.6.0" ] && pass "terraform $tfv (1.6 or newer)" \
  || fail "terraform 1.6 or newer required (found $tfv)"

info "Settings in terraform/terraform.tfvars"
tfvars="$TF_DIR/terraform.tfvars"
if grep -q '"your-name"' "$tfvars" && ! ls "$TF_DIR"/*.auto.tfvars >/dev/null 2>&1; then
  warn "tags.Owner is still \"your-name\" (set it in terraform.tfvars or a *.auto.tfvars file)"
else
  pass "Owner tag set"
fi
grep -q 'refs/tags/v1.3.0$' <<<"$(git ls-remote --tags https://github.com/bkrrajmali/aws-terraform-modules 2>/dev/null)" \
  && pass "module library tag v1.3.0 reachable" || fail "cannot reach tag v1.3.0 of bkrrajmali/aws-terraform-modules"

info "AWS access"
if id=$(aws sts get-caller-identity --output json 2>/dev/null); then
  pass "signed in as $(jq -r .Arn <<<"$id")"
else
  fail "aws sts get-caller-identity failed: configure credentials (aws configure)"
fi
region=$(sed -nE 's/^[[:space:]]*region[[:space:]]*=[[:space:]]*"([a-z0-9-]+)".*/\1/p' "$tfvars" | head -1)
aws ec2 describe-availability-zones --region "${region:-us-east-1}" --query 'length(AvailabilityZones)' --output text >/dev/null 2>&1 \
  && pass "region ${region:-us-east-1} reachable" || fail "region ${region:-us-east-1} not reachable"
summary
