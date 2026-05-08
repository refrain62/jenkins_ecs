# AWS ECS上でのJenkins Blue-Greenデプロイメント実装計画

この計画書は、AWS ECS Fargate上でJenkinsコントローラーを稼働させ、Blue-Greenデプロイメント、EFSによるデータ永続化（パス分離）、および並列ECSエージェントを構成するための手順をまとめたものです。管理にはOpenTofuを使用します。

## 1. 目的
*   JenkinsコントローラーをAWS ECS Fargateで稼働させる。
*   バージョンアップやプラグイン変更を安全に行うため、Blue-Greenデプロイメントを実装する。
*   Blue環境とGreen環境のデータを分離するため、EFS内で異なるパスを使用する。
*   ビルドジョブを並列で実行するため、動的なECSエージェントを構成する。
*   インフラ全体をOpenTofu (IaC) で管理する。

## 2. アーキテクチャ概要
### ネットワーク (VPC)
*   パブリックサブネット×2 (ALB用)、プライベートサブネット×2 (ECS/EFS用) の標準構成。
*   NAT Gatewayを配置し、プライベートサブネットから外部への通信を許可（プラグイン取得等に必要）。

### 永続化ストレージ (EFS)
*   単一のEFSファイルシステムを作成。
*   ディレクトリを分離（例: `/jenkins_home/blue` と `/jenkins_home/green`）。
*   アップグレード時は、BlueのデータをGreenのパスにコピーして開始。

### ロードバランシング (ALB)
*   パブリックサブネットにALBを配置。
*   **リスナー**:
    *   `Production`: 本番用トラフィックを現在のアクティブ環境（BlueまたはGreen）にルーティング。
    *   `Test`: 検証用トラフィックを非アクティブ環境にルーティング（動作確認用）。
*   **ターゲットグループ**: `tg-jenkins-blue` と `tg-jenkins-green` を用意。

### コンピューティング (ECS)
*   **クラスター**: `jenkins-cluster`。
*   **コントローラー**: Fargateタイプで実行。各環境に対応するEFSパスをマウント。
*   **エージェント**: JenkinsのECS Pluginを使用し、ジョブ実行時に並列でFargateタスクを起動。

---

## 3. タスク進捗管理
各フェーズの進捗をここで管理します。

| ID | カテゴリ | タスク内容 | 状態 | 担当/備考 |
|:---|:---|:---|:---:|:---|
| 1.1 | 基礎インフラ | VPC, サブネット, NAT Gatewayの作成 | 完了 | OpenTofu |
| 1.2 | 基礎インフラ | IAMロール (TaskExecution, ControllerRole) の作成 | 完了 | OpenTofu |
| 1.3 | 基礎インフラ | EFSおよびマウントターゲットの作成 | 完了 | OpenTofu |
| 2.1 | ECS構成 | ECSクラスターの定義 | 完了 | OpenTofu |
| 2.2 | ECS構成 | Blue/Green用のタスク定義およびサービスの作成 | 完了 | OpenTofu |
| 2.3 | ALB構成 | ALB, リスナー, ターゲットグループの作成 | 完了 | OpenTofu |
| 3.1 | Jenkins設定 | JCasC (Configuration as Code) による設定ファイルの準備 | 完了 | Template作成済 |
| 3.2 | Jenkins設定 | ECS Pluginの設定（並列エージェント用） | 完了 | Template作成済 |
| 4.1 | 運用フロー | データ同期スクリプト（Blue -> Green）の作成 | 完了 | scripts/sync_jenkins_data.sh |
| 4.2 | 運用フロー | 切り替え手順（OpenTofu apply）の確立 | 完了 | READMEに記載 |
| 5.1 | 開発環境 | miniStack (AWS互換) 対応 | 完了 | main.tf のエンドポイント設定 |

---

## 4. 実装ステップの詳細

### 開発環境のセットアップ (miniStack)
本プロジェクトはローカル開発環境として [miniStack](https://github.com/ministackorg/ministack) を使用します。

1.  **miniStackの起動**: `awsl` コマンドが使用可能な状態でエミュレーターを起動してください。
2.  **OpenTofuの設定**: `terraform/main.tf` にて、すべてのエンドポイントが `http://localhost:4566` に向くよう構成されています。
3.  **初期化**:
    ```bash
    cd terraform
    tofu init
    ```
    ※ `tofu` コマンドにパスが通っていない場合は、フルパスを指定して実行してください。

### フェーズ 1: 基盤構築 (OpenTofu)
1. ネットワークとセキュリティグループの定義。
2. JenkinsコントローラーがECSエージェントを起動するためのIAM権限設定。
3. EFSのセットアップと、各サブネットへのマウント。
4. **JCasC設定の自動化**: `terraform/jcasc.tf` により、Jenkinsの設定がSSMパラメータストア経由で自動適用されます。

### フェーズ 2: Jenkinsコントローラーの展開
1. `jenkins-blue` と `jenkins-green` の2つのサービスを定義。
2. ALBの初期設定を行い、まずはBlue環境にトラフィックを向ける。

### フェーズ 3: 並列実行の設定
1. Jenkins管理画面（またはJCasC）でECSクラウドを設定。
2. `instanceCap` を調整し、並列実行可能なタスク上限を設定。

### フェーズ 4: アップグレードフロー
1. 既存のEFSデータを新しい環境েরパスにコピー。
2. OpenTofuの変数を更新し、新しいイメージやプラグイン構成でGreenを起動。
3. Testポートで動作確認後、本番リスナーのターゲットをGreenに変更。

## 5. 検証およびテスト項目
*   コンテナ再起動後もEFS上のデータが保持されているか。
*   複数のビルドを同時に実行した際、ECSタスクが並列で起動するか。
*   BlueからGreenへの切り替えが正常に行われ、データが引き継がれているか。

---

## 6. 運用・利用ガイド

### プロジェクト構成
```text
.
├── terraform/              # インフラ定義 (OpenTofu)
│   ├── main.tf             # プロバイダー設定
│   ├── variables.tf        # 変数定義
│   ├── outputs.tf          # 設定に必要な情報の出力
│   ├── vpc.tf              # ネットワーク (VPC, Subnet, NATGW)
│   ├── efs.tf              # ストレージ (EFS + Access Points)
│   ├── iam.tf              # 権限管理 (ECS Task/Execution Role)
│   ├── security_groups.tf  # セキュリティグループ
│   ├── alb.tf              # ロードバランサー (B/G用リスナー)
│   ├── ecs_cluster.tf      # ECSクラスター
│   └── ecs_services.tf     # Jenkinsサービス (Blue/Green)
├── jenkins/                # Jenkins設定関連
│   └── jenkins.yaml.template # Jenkins JCasC 設定テンプレート
└── scripts/
    └── sync_jenkins_data.sh # 環境間データ同期スクリプト
```

### アップグレード・メンテナンス手順
1.  **データの同期**: 
    `scripts/sync_jenkins_data.sh` を使用して、稼働中の環境（例: Blue）から新しい環境（例: Green）へデータを同期します。
2.  **IaCの更新**: 
    `terraform/ecs_services.tf` でGreenサービスの `desired_count` を `1` に設定し、イメージタグ等を更新して `tofu apply` を実行します。
3.  **動作確認**: 
    ALBのテスト用ポート（デフォルト: 8080）にアクセスし、新しい環境が正しく動作しているか確認します。
4.  **トラフィック切り替え**: 
    ALBのプロダクションリスナー（Port 80）のターゲットグループをGreenに変更し、本番トラフィックを切り替えます。

### 並列エージェントの利用
Jenkins管理画面の「システムの管理」→「システム設定」→「クラウド」にあるECSの設定を確認してください。`jenkins/jenkins.yaml.template` の内容が反映されていれば、ジョブ実行時に自動的にFargateタスクが起動し、並列でビルドが行われます。
