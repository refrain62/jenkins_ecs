# ECSタスク実行ロール（Fargateがイメージをプルしたりログを出すために使う権限）
resource "aws_iam_role" "ecs_task_execution_role" {
  name = "${var.project_name}-ecs-task-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })
}

# 標準的なECS実行ポリシーをアタッチ
resource "aws_iam_role_policy_attachment" "ecs_task_execution_role_policy" {
  role       = aws_iam_role.ecs_task_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# SSMパラメータストア（JCasC設定）の読み取り権限を追加
resource "aws_iam_role_policy" "ssm_read_policy" {
  name = "${var.project_name}-ssm-read-policy"
  role = aws_iam_role.ecs_task_execution_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameters",
          "secretsmanager:GetSecretValue", # SecureStringを使う場合に必要
          "kms:Decrypt"                    # デフォルトのSSM KMSキーを使用する場合に必要になることがある
        ]
        Resource = "*" # 本来は特定のリソースに絞るべきだが、簡略化のため
      }
    ]
  })
}

# Jenkinsコントローラー用タスクロール（Jenkins本体がAWSリソースを操作するための権限）
resource "aws_iam_role" "jenkins_controller_role" {
  name = "${var.project_name}-jenkins-controller-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })
}

# ECS Plugin用ポリシー（Jenkinsがビルド用の子タスクをECSで起動するために必要）
resource "aws_iam_role_policy" "jenkins_ecs_plugin_policy" {
  name = "${var.project_name}-jenkins-ecs-plugin-policy"
  role = aws_iam_role.jenkins_controller_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecs:RunTask",               # 子タスクの起動
          "ecs:StopTask",              # 子タスクの停止
          "ecs:DescribeTasks",         # タスクの状態確認
          "ecs:RegisterTaskDefinition",# タスク定義の登録
          "ecs:DeregisterTaskDefinition",
          "ecs:ListClusters",
          "ecs:DescribeClusters",
          "ecs:ListTaskDefinitions",
          "ecs:DescribeTaskDefinition",
          "iam:PassRole"               # 起動するタスクにロールを渡す権限
        ]
        Resource = "*"
      }
    ]
  })
}
