# Jenkinsコントローラー用のセキュリティグループ
resource "aws_security_group" "jenkins_controller" {
  name        = "${var.project_name}-jenkins-controller-sg"
  description = "Security group for Jenkins Controller"
  vpc_id      = aws_vpc.main.id

  # 全ての外部への通信を許可（プラグインのダウンロードなどに必要）
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-jenkins-controller-sg"
  }
}

# ALBからのアクセス（8080番）を許可するルール
resource "aws_security_group_rule" "jenkins_controller_allow_alb" {
  type                     = "ingress"
  from_port                = 8080
  to_port                  = 8080
  protocol                 = "tcp"
  security_group_id        = aws_security_group.jenkins_controller.id
  source_security_group_id = aws_security_group.alb.id
}

# ロードバランサー（ALB）用のセキュリティグループ
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb-sg"
  description = "Security group for ALB"
  vpc_id      = aws_vpc.main.id

  # 80番ポート（本番用）
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # 8080番ポート（テスト・切り替え確認用）
  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # コンテナへの通信を許可
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-alb-sg"
  }
}
