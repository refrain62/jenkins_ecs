# アプリケーションロードバランサー（ALB）の本体
resource "aws_lb" "main" {
  name               = "${var.project_name}-alb"
  internal           = false # インターネットからアクセス可能
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id

  tags = {
    Name = "${var.project_name}-alb"
  }
}

# Blue環境用のターゲットグループ（8080ポートのコンテナへ配送）
resource "aws_lb_target_group" "blue" {
  name        = "${var.project_name}-tg-blue"
  port        = 8080
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"

  health_check {
    path                = "/login" # Jenkinsが起動しているか確認するパス
    port                = "traffic-port"
    healthy_threshold   = 2
    unhealthy_threshold = 10
    timeout             = 5
    interval            = 30
    matcher             = "200"
  }
}

# Green環境用のターゲットグループ
resource "aws_lb_target_group" "green" {
  name        = "${var.project_name}-tg-green"
  port        = 8080
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"

  health_check {
    path                = "/login"
    port                = "traffic-port"
    healthy_threshold   = 2
    unhealthy_threshold = 10
    timeout             = 5
    interval            = 30
    matcher             = "200"
  }
}

# 本番用リスナー（ポート80）
# BlueまたはGreenのどちらか「稼働中」の環境にトラフィックを流します。
resource "aws_lb_listener" "production" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.blue.arn # 初期状態はBlue向き
  }

  # Tofu apply時に勝手にBlueに戻らないように、手動やスクリプトでの変更を無視するように設定
  lifecycle {
    ignore_changes = [default_action]
  }
}

# テスト・切り替え確認用リスナー（ポート8080）
# 待機中の環境（Greenなど）にアクセスして動作確認するために使います。
resource "aws_lb_listener" "test" {
  load_balancer_arn = aws_lb.main.arn
  port              = "8080"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.green.arn # 初期状態はGreen向き
  }

  lifecycle {
    ignore_changes = [default_action]
  }
}
