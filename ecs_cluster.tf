# ECSクラスターの定義（Jenkins本体とエージェントが動く場所）
resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-cluster"

  # Container Insightsを有効にしてメトリクスを収集
  setting {
    name  = "containerInsights"
    value = "enabled"
  }
}

# CloudWatchロググループ（コンテナのログを保存）
resource "aws_cloudwatch_log_group" "jenkins" {
  name              = "/ecs/${var.project_name}"
  retention_in_days = 30 # 30日間保存
}
