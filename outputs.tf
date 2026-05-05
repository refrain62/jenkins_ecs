output "vpc_id" {
  description = "作成されたVPCのID"
  value       = aws_vpc.main.id
}

output "alb_dns_name" {
  description = "JenkinsにアクセスするためのALBのDNS名"
  value       = aws_lb.main.dns_name
}

output "ecs_cluster_arn" {
  description = "ECSクラスターのARN"
  value       = aws_ecs_cluster.main.arn
}

output "efs_id" {
  description = "EFSのID"
  value       = aws_efs_file_system.jenkins.id
}

output "private_subnets" {
  description = "プライベートサブネットのIDリスト（カンマ区切り）"
  value       = join(",", aws_subnet.private[*].id)
}

output "jenkins_controller_sg_id" {
  description = "JenkinsコントローラーのセキュリティグループID"
  value       = aws_security_group.jenkins_controller.id
}

output "execution_role_arn" {
  description = "ECSタスク実行ロールのARN"
  value       = aws_iam_role.ecs_task_execution_role.arn
}

output "task_role_arn" {
  description = "JenkinsコントローラータスクロールのARN"
  value       = aws_iam_role.jenkins_controller_role.arn
}
