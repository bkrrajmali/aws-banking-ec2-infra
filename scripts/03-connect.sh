#!/usr/bin/env bash
# How to reach the server. Usage:
#   scripts/03-connect.sh                         print the connection details
#   scripts/03-connect.sh ec2                     open a shell on the server (Session Manager)
#   scripts/03-connect.sh tunnel [remote] [local] forward a server port to your PC (default 8080 -> 8090)
. "$(dirname "$0")/lib.sh"
need aws terraform
load_env
case "${1:-}" in
ec2)
  need session-manager-plugin
  aws ssm start-session --target "$INSTANCE_ID" ;;
tunnel)
  need session-manager-plugin
  remote="${2:-8080}"; local_port="${3:-8090}"
  info "Server port $remote -> http://localhost:$local_port  (leave this window open; Ctrl+C to stop)"
  aws ssm start-session --target "$INSTANCE_ID" --document-name AWS-StartPortForwardingSession \
    --parameters "{\"portNumber\":[\"$remote\"],\"localPortNumber\":[\"$local_port\"]}" ;;
*)
  cat <<EOT
EC2 server : $INSTANCE_ID ($(tf_out ec2_private_ip), private)
Shell      : $(tf_out ec2_session_command)
             (or: scripts/03-connect.sh ec2, then: sudo -i)
Web app    : scripts/03-connect.sh tunnel      -> http://localhost:8090 reaches port 8080 on the server
IAM role   : $(tf_out ec2_role_name)
EOT
  ;;
esac
