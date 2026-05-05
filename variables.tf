variable "aws_region" {
  description = "AWSのリソースを作成するリージョン（東京リージョンなど）"
  type        = string
  default     = "ap-northeast-1"
}

variable "project_name" {
  description = "プロジェクト名。各リソースの名前（Prefix）に使われます"
  type        = string
  default     = "jenkins-ecs"
}

variable "vpc_cidr" {
  description = "VPC全体のネットワーク範囲（CIDR形式）"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnets" {
  description = "パブリックサブネット（ALBなど外部公開用）のリスト"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnets" {
  description = "プライベートサブネット（ECSやEFSなど、直接外部に出さない用）のリスト"
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.11.0/24"]
}
