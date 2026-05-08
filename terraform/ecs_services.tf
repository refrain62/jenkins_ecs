# Jenkinsコントローラーのタスク定義（コンテナのスペックや設定）
resource "aws_ecs_task_definition" "jenkins_controller" {
  for_each = toset(["blue", "green"]) # Blue用とGreen用の2つを作成

  family                   = "${var.project_name}-controller-${each.key}"
  network_mode             = "awsvpc" # Fargateはこれ一択
  requires_compatibilities = ["FARGATE"]
  cpu                      = 1024 # 1 vCPU
  memory                   = 2048 # 2 GB
  execution_role_arn       = aws_iam_role.ecs_task_execution_role.arn
  task_role_arn            = aws_iam_role.jenkins_controller_role.arn

  container_definitions = jsonencode([
    {
      name  = "jenkins-controller"
      image = "jenkins/jenkins:lts" # 本番運用ではバージョンを固定（例: jenkins/jenkins:2.440.3-lts）
      
      # 起動時にSSMから取得した設定をYAMLファイルとして書き出す
      entryPoint = ["sh", "-c", "echo \"$JCASC_CONTENT\" > /var/jenkins_home/casc.yaml && exec /usr/bin/tini -- /usr/local/bin/jenkins.sh"]
      
      portMappings = [
        {
          containerPort = 8080 # JenkinsのWeb画面用
          hostPort      = 8080
          protocol      = "tcp"
        },
        {
          containerPort = 50000 # エージェントとの通信用（JNLP）
          hostPort      = 50000
          protocol      = "tcp"
        }
      ]
      environment = [
        {
          name  = "JAVA_OPTS"
          value = "-Djenkins.install.runSetupWizard=false" # 初期セットアップウィザードをスキップ
        },
        {
          name  = "CASC_JENKINS_CONFIG"
          value = "/var/jenkins_home/casc.yaml" # JCasCの設定ファイルのパスを指定
        }
      ]
      secrets = [
        {
          name      = "JCASC_CONTENT"
          valueFrom = aws_ssm_parameter.jenkins_config.arn
        }
      ]
      mountPoints = [
        {
          sourceVolume  = "jenkins-home"
          containerPath = "/var/jenkins_home"
          readOnly      = false
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.jenkins.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "controller-${each.key}"
        }
      }
    }
  ])

  # EFSボリュームの設定
  volume {
    name = "jenkins-home"
    efs_volume_configuration {
      file_system_id     = aws_efs_file_system.jenkins.id
      transit_encryption = "ENABLED"
      authorization_config {
        # ここでBlue/Greenそれぞれのアクセスポイントを使い分けることで、データを分離します
        access_point_id = each.key == "blue" ? aws_efs_access_point.blue.id : aws_efs_access_point.green.id
        iam             = "ENABLED"
      }
    }
  }
}

# Blue環境のECSサービス
resource "aws_ecs_service" "jenkins_blue" {
  name            = "${var.project_name}-blue"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.jenkins_controller["blue"].arn
  desired_count   = 1 # 初期状態で起動させる
  launch_type     = "FARGATE"

  network_configuration {
    subnets         = aws_subnet.private[*].id
    security_groups = [aws_security_group.jenkins_controller.id]
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.blue.arn
    container_name   = "jenkins-controller"
    container_port   = 8080
  }
}

# Green環境のECSサービス
resource "aws_ecs_service" "jenkins_green" {
  name            = "${var.project_name}-green"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.jenkins_controller["green"].arn
  desired_count   = 0 # 初期状態では待機（0個）
  launch_type     = "FARGATE"

  network_configuration {
    subnets         = aws_subnet.private[*].id
    security_groups = [aws_security_group.jenkins_controller.id]
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.green.arn
    container_name   = "jenkins-controller"
    container_port   = 8080
  }
}
