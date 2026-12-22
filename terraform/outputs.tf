output "region" {
  value = var.region
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "public_subnet_ids" {
  value = module.public_subnets.subnet_ids
}

output "private_subnet_ids" {
  value = module.private_subnets.subnet_ids
}

output "ec2_instance_id" {
  value = module.ec2.instance_id
}

output "ec2_private_ip" {
  value = module.ec2.private_ip
}

output "ec2_role_name" {
  description = "IAM role of the server: attach extra policies here (e.g. CloudWatchAgentServerPolicy)."
  value       = module.ec2_role.role_name
}

output "ec2_session_command" {
  description = "Open a shell on the EC2 server (needs the Session Manager plugin)."
  value       = "aws ssm start-session --region ${var.region} --target ${module.ec2.instance_id}"
}

output "app_tunnel_command" {
  description = "Reach a web app on port 8080 of the server at http://localhost:8090 on your PC."
  value       = "aws ssm start-session --region ${var.region} --target ${module.ec2.instance_id} --document-name AWS-StartPortForwardingSession --parameters '{\"portNumber\":[\"8080\"],\"localPortNumber\":[\"8090\"]}'"
}
