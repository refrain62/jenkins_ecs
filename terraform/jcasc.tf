# Jenkins Configuration as Code (JCasC) の設定をレンダリングしてSSMパラメータストアに保存します
resource "aws_ssm_parameter" "jenkins_config" {
  name  = "/${var.project_name}/jenkins-config"
  type  = "SecureString"
  value = templatefile("${path.module}/../jenkins/jenkins.yaml.template", {
    REPLACE_WITH_CLUSTER_ARN         = aws_ecs_cluster.main.arn
    REPLACE_WITH_REGION              = var.aws_region
    REPLACE_WITH_ALB_URL             = "http://${aws_lb.main.dns_name}"
    REPLACE_WITH_CONTROLLER_SG       = aws_security_group.jenkins_controller.id
    REPLACE_WITH_PRIVATE_SUBNETS     = join(",", aws_subnet.private[*].id)
    REPLACE_WITH_EXECUTION_ROLE_ARN  = aws_iam_role.ecs_task_execution_role.arn
    REPLACE_WITH_CONTROLLER_ROLE_ARN = aws_iam_role.jenkins_controller_role.arn
  })

  tags = {
    Name = "${var.project_name}-jenkins-config"
  }
}
