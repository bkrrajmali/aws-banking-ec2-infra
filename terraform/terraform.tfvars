# All settings for this project. Change values here, then run scripts/01-deploy.sh.
# Anything you remove falls back to the default in variables.tf.

region      = "us-east-1"
project     = "banking-ec2" # name prefix for every resource
environment = "sandbox"

tags = {
  Owner = "your-name" # change me
}

network = {
  vpc_cidr             = "10.60.0.0/16"
  az_count             = 2
  public_subnet_cidrs  = ["10.60.0.0/24", "10.60.1.0/24"]
  private_subnet_cidrs = ["10.60.16.0/20", "10.60.32.0/20"]
}

ec2 = {
  instance_type    = "t3.small"
  volume_size      = 20
  cloudwatch_agent = false # true = Terraform attaches CloudWatchAgentServerPolicy for you
}
