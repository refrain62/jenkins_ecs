# Jenkinsのデータを保存する共有ストレージ（EFS）
resource "aws_efs_file_system" "jenkins" {
  creation_token = "${var.project_name}-efs"
  encrypted      = true # データを暗号化して保存

  tags = {
    Name = "${var.project_name}-efs"
  }
}

# 各サブネットからEFSにアクセスするための「マウントターゲット」
resource "aws_efs_mount_target" "jenkins" {
  count           = length(var.private_subnets)
  file_system_id  = aws_efs_file_system.jenkins.id
  subnet_id       = aws_subnet.private[count.index].id
  security_groups = [aws_security_group.efs.id] # EFS専用のSGを適用
}

# EFSのセキュリティグループ（2049番ポートを許可）
resource "aws_security_group" "efs" {
  name        = "${var.project_name}-efs-sg"
  description = "Security group for EFS"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port       = 2049
    to_port         = 2049
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkins_controller.id] # Jenkins本体からのアクセスのみ許可
  }

  tags = {
    Name = "${var.project_name}-efs-sg"
  }
}

# --- Blue/Green分離のためのアクセスポイント ---
# アクセスポイントを使うと、コンテナがマウントした瞬間に特定のディレクトリをルート（/）として扱えます。
# また、権限（UID/GID）を強制できるため、権限エラーを防げます。

resource "aws_efs_access_point" "blue" {
  file_system_id = aws_efs_file_system.jenkins.id

  # コンテナ内での実行ユーザーをUID 1000 (jenkinsユーザー) に固定
  posix_user {
    gid = 1000
    uid = 1000
  }

  # EFS内の /blue ディレクトリをこのアクセスポイントのルートにする
  root_directory {
    path = "/blue"
    creation_info {
      owner_gid   = 1000
      owner_uid   = 1000
      permissions = "755"
    }
  }
}

resource "aws_efs_access_point" "green" {
  file_system_id = aws_efs_file_system.jenkins.id

  posix_user {
    gid = 1000
    uid = 1000
  }

  # EFS内の /green ディレクトリをこのアクセスポイントのルートにする
  root_directory {
    path = "/green"
    creation_info {
      owner_gid   = 1000
      owner_uid   = 1000
      permissions = "755"
    }
  }
}
