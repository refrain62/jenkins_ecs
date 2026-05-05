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

# AWSプロバイダーの設定（どのリージョンに作るか）
provider "aws" {
  region = var.aws_region
}
