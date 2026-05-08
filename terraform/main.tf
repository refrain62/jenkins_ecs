# OpenTofu/Terraformの基本設定
terraform {
  required_version = ">= 1.0" # 使用するTofuの最低バージョン
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0" # AWSプロバイダーのバージョン指定
    }
  }
}

# AWSプロバイダーの設定
provider "aws" {
  region = var.aws_region

  # miniStack 用の設定
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  s3_use_path_style           = true

  endpoints {
    ec2            = "http://localhost:4566"
    ecs            = "http://localhost:4566"
    efs            = "http://localhost:4566"
    iam            = "http://localhost:4566"
    route53        = "http://localhost:4566"
    s3             = "http://localhost:4566"
    ssm            = "http://localhost:4566"
    sts            = "http://localhost:4566"
    cloudwatch     = "http://localhost:4566"
    logs           = "http://localhost:4566"
    elb            = "http://localhost:4566" # ELB Classic
    elbv2          = "http://localhost:4566" # ALB/NLB
    servicediscovery = "http://localhost:4566"
  }
}
