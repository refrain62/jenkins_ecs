#!/bin/bash
# sync_jenkins_data.sh - Blue環境からGreen環境へデータを同期するスクリプト

set -e

EFS_ID=$1
FROM_DIR=$2 # 同期元ディレクトリ（例: blue）
TO_DIR=$3   # 同期先ディレクトリ（例: green）

if [ -z "$EFS_ID" ] || [ -z "$FROM_DIR" ] || [ -z "$TO_DIR" ]; then
    echo "使用法: $0 <EFS_ID> <FROM_DIR> <TO_DIR>"
    echo "例: $0 fs-12345678 blue green"
    exit 1
fi

MOUNT_POINT="/mnt/efs"
mkdir -p $MOUNT_POINT

# 注意: このスクリプトはEFSへのマウント権限を持つ環境（EC2など）で実行してください
# Fargateのワンショットタスクとして動かすよう改修することも可能です
echo "EFS $EFS_ID をマウントしています..."
mount -t nfs4 -o nfsvers=4.1,rsize=1048576,wsize=1048576,hard,timeo=600,retrans=2,noresvport $EFS_ID.efs.ap-northeast-1.amazonaws.com:/ $MOUNT_POINT

echo "$FROM_DIR から $TO_DIR へデータを同期しています..."
# ログやキャッシュ、一時的なワークスペースを除外して高速化
rsync -av --progress --delete \
    --exclude='logs/' \
    --exclude='caches/' \
    --exclude='workspace/' \
    $MOUNT_POINT/$FROM_DIR/ $MOUNT_POINT/$TO_DIR/

echo "EFS をアンマウントしています..."
umount $MOUNT_POINT

echo "データ同期が完了しました。"
