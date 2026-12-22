#!/usr/bin/env bash
# Check the server is up, private, locked down and reachable through Session Manager.
. "$(dirname "$0")/lib.sh"
need aws jq terraform
load_env

info "Network"
vpc=$(tf_out vpc_id)
s=$(aws ec2 describe-vpcs --vpc-ids "$vpc" --query 'Vpcs[0].State' --output text 2>/dev/null || echo MISSING)
[ "$s" = available ] && pass "VPC $vpc is available" || fail "VPC $vpc is $s"
nat=$(aws ec2 describe-nat-gateways --filter "Name=vpc-id,Values=$vpc" "Name=state,Values=available" --query 'length(NatGateways)' --output text 2>/dev/null || echo 0)
[ "${nat:-0}" -ge 1 ] && pass "NAT gateway available (outbound internet for the server)" || fail "no available NAT gateway"

info "EC2 server"
inst=$(aws ec2 describe-instances --instance-ids "$INSTANCE_ID" --query 'Reservations[0].Instances[0]' --output json 2>/dev/null || echo '{}')
s=$(jq -r '.State.Name // "MISSING"' <<<"$inst")
[ "$s" = running ] && pass "server $INSTANCE_ID is running ($(jq -r .InstanceType <<<"$inst"), $(jq -r .PrivateIpAddress <<<"$inst"))" || fail "server $INSTANCE_ID is $s"
[ "$(jq -r '.PublicIpAddress // "none"' <<<"$inst")" = none ] && pass "no public IP" || fail "server has a public IP"
[ "$(jq -r '.MetadataOptions.HttpTokens' <<<"$inst")" = required ] && pass "IMDSv2 required" || fail "IMDSv1 still allowed"
[ "$(jq -r '.KeyName // "none"' <<<"$inst")" = none ] && pass "no SSH key pair" || fail "an SSH key pair is attached"
sg=$(jq -r '.SecurityGroups[0].GroupId' <<<"$inst")
in=$(aws ec2 describe-security-groups --group-ids "$sg" --query 'length(SecurityGroups[0].IpPermissions)' --output text 2>/dev/null || echo ?)
[ "$in" = 0 ] && pass "security group $sg has no inbound rules" || fail "security group $sg has $in inbound rule(s)"
ping=$(aws ssm describe-instance-information --filters "Key=InstanceIds,Values=$INSTANCE_ID" --query 'InstanceInformationList[0].PingStatus' --output text 2>/dev/null || echo None)
[ "$ping" = Online ] && pass "Session Manager can reach it (Online)" || fail "Session Manager status: $ping (wait 3-5 minutes after the first deploy)"

summary
