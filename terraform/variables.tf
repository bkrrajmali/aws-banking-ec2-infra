# Every setting lives here and is set in terraform.tfvars.
# Each block below is one section of terraform.tfvars; any key you leave out
# keeps the default shown here.

# =============================== General ===================================
variable "region" {
  description = "AWS region for everything."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Name prefix for every resource."
  type        = string
  default     = "banking-ec2"
}

variable "environment" {
  description = "Value of the Environment tag."
  type        = string
  default     = "sandbox"
}

variable "tags" {
  description = "Extra tags added to every resource (e.g. Owner, CostCenter)."
  type        = map(string)
  default     = {}
}

# =============================== Network ===================================
variable "network" {
  description = "VPC, subnets and NAT. One NAT gateway gives the private server outbound internet (packages, Session Manager)."
  type = object({
    vpc_cidr             = optional(string, "10.60.0.0/16")
    az_count             = optional(number, 2)
    public_subnet_cidrs  = optional(list(string), ["10.60.0.0/24", "10.60.1.0/24"])
    private_subnet_cidrs = optional(list(string), ["10.60.16.0/20", "10.60.32.0/20"])
    exclude_zone_ids     = optional(list(string), []) # AZ IDs to skip, e.g. ["use1-az3"]
  })
  default = {}

  validation {
    condition     = length(var.network.public_subnet_cidrs) == var.network.az_count && length(var.network.private_subnet_cidrs) == var.network.az_count
    error_message = "Give exactly az_count public and az_count private subnet CIDRs."
  }
}

# ================================= EC2 =====================================
variable "ec2" {
  description = "One private Amazon Linux 2023 server, reached through Session Manager."
  type = object({
    instance_type     = optional(string, "t3.small")
    volume_size       = optional(number, 20)
    ami_ssm_parameter = optional(string, "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64")
    # true = Terraform also attaches CloudWatchAgentServerPolicy to the server's role.
    # Leave false to attach it yourself in the IAM console (then detach it before destroy).
    cloudwatch_agent = optional(bool, false)
  })
  default = {}
}
