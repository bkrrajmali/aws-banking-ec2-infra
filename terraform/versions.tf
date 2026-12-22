terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
  }

  # Local state by default. For a team, use an S3 backend with locking:
  # backend "s3" {}
}

provider "aws" {
  region = var.region

  default_tags {
    tags = merge({
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
    }, var.tags)
  }
}

data "aws_partition" "current" {}
data "aws_availability_zones" "available" {
  state            = "available"
  exclude_zone_ids = var.network.exclude_zone_ids
}

locals {
  name       = var.project
  azs        = slice(data.aws_availability_zones.available.names, 0, var.network.az_count)
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy"
}
