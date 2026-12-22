#!/usr/bin/env bash
# Delete everything this project created. Extra arguments go to terraform destroy.
. "$(dirname "$0")/lib.sh"
need terraform
project=$(sed -nE 's/^[[:space:]]*project[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' "$TF_DIR/terraform.tfvars" | head -1)
role="${project:-banking-ec2}-ec2"
# Policies attached by hand (e.g. CloudWatchAgentServerPolicy from the console) block deleting the role.
keep="AmazonSSMManagedInstanceCore"
grep -Eq 'cloudwatch_agent[[:space:]]*=[[:space:]]*true' "$TF_DIR"/*.tfvars 2>/dev/null && keep="$keep CloudWatchAgentServerPolicy"
if command -v aws >/dev/null; then
  for arn in $(aws iam list-attached-role-policies --role-name "$role" --query 'AttachedPolicies[].PolicyArn' --output text 2>/dev/null); do
    case " $keep " in *" ${arn##*/} "*) continue ;; esac
    warn "role $role has ${arn##*/}, which Terraform did not attach. Detach it first or destroy fails:"
    echo "  aws iam detach-role-policy --role-name $role --policy-arn $arn"
  done
fi
terraform -chdir="$TF_DIR" destroy -input=false "$@"
info "Destroyed. Check nothing tagged Project=${project} is left:"
echo "  aws resourcegroupstaggingapi get-resources --tag-filters Key=Project,Values=${project} --query 'ResourceTagMappingList[].ResourceARN'"
