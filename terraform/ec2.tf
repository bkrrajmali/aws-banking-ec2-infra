# A private Amazon Linux 2023 server. No SSH key and no inbound rules:
# you log in with AWS Systems Manager Session Manager.
data "aws_ssm_parameter" "al2023" {
  name = var.ec2.ami_ssm_parameter
}

module "ec2_role" {
  source = "git::https://github.com/bkrrajmali/aws-terraform-modules.git//modules/iam-role?ref=v1.3.0"

  name        = "${local.name}-ec2"
  description = "EC2 server: Session Manager access (and CloudWatch Agent when enabled)"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = "sts:AssumeRole", Principal = { Service = "ec2.amazonaws.com" } }]
  })
  policy_arns = concat(
    ["${local.policy_arn}/AmazonSSMManagedInstanceCore"],
    var.ec2.cloudwatch_agent ? ["${local.policy_arn}/CloudWatchAgentServerPolicy"] : [],
  )
}

module "ec2_profile" {
  source = "git::https://github.com/bkrrajmali/aws-terraform-modules.git//modules/iam-instance-profile?ref=v1.3.0"

  name      = "${local.name}-ec2"
  role_name = module.ec2_role.role_name
}

module "ec2_sg" {
  source = "git::https://github.com/bkrrajmali/aws-terraform-modules.git//modules/security-group-custom?ref=v1.3.0"

  name        = "${local.name}-ec2"
  description = "No inbound. Administration via SSM Session Manager only."
  vpc_id      = module.vpc.vpc_id
  ingress     = {}
}

module "ec2" {
  source = "git::https://github.com/bkrrajmali/aws-terraform-modules.git//modules/ec2?ref=v1.3.0"

  name                        = "${local.name}-server"
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = var.ec2.instance_type
  subnet_id                   = module.private_subnets.subnet_ids[0]
  vpc_security_group_ids      = [module.ec2_sg.security_group_id]
  associate_public_ip_address = false
  iam_instance_profile        = module.ec2_profile.name
  volume_size                 = var.ec2.volume_size
  metadata_hop_limit          = 1 # IMDSv2 only

  depends_on = [module.private_route_table] # outbound internet (for SSM) is ready first
}
