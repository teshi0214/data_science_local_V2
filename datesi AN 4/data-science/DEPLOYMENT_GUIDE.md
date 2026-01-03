# Data Science Agent - デプロイガイド

Google ADK Data Science AgentをVertex AI Agent Engineにデプロイするための完全ガイドです。

## 📋 目次

1. [クイックスタート（TL;DR）](#クイックスタートtldr)
2. [前提条件](#前提条件)
3. [環境構築](#環境構築)
4. [GCP設定](#gcp設定)
5. [環境変数の設定](#環境変数の設定)
6. [デプロイ実行](#デプロイ実行)
7. [動作確認](#動作確認)
8. [トラブルシューティング](#トラブルシューティング)
9. [エージェントの機能](#エージェントの機能)

---

## 🚀 クイックスタート（TL;DR）

**経験者向け**: 以下の4ステップで完了します。

### 必要なスクリプト

| スクリプト | 用途 | 実行タイミング |
|-----------|------|---------------|
| `setup_permissions.sh` | GCP権限設定 | 初回のみ |
| `setup_sample_data.sh` | サンプルデータ作成 | 初回のみ |
| `deploy.sh` | Agent Engineへデプロイ | デプロイ時 |

### セットアップ手順

```bash
# 0. 前提: gcloud認証済み、uv インストール済み
cd /path/to/data-science
source .venv/bin/activate

# 1. 権限設定（初回のみ）
chmod +x setup_permissions.sh
./setup_permissions.sh

# 2. サンプルデータ作成（初回のみ）
chmod +x setup_sample_data.sh
./setup_sample_data.sh

# 3. 環境変数を編集
cp .env.example .env
# .env を編集（PROJECT_ID, DATASET_ID等）

# 4. ローカルテスト
adk web data_science
# → http://localhost:8000 で動作確認

# 5. デプロイ
chmod +x deploy.sh
./deploy.sh
```

### 最小限の.env設定

```bash
GOOGLE_GENAI_USE_VERTEXAI=1
GOOGLE_CLOUD_PROJECT=your-project-id
GOOGLE_CLOUD_LOCATION=us-central1
BQ_COMPUTE_PROJECT_ID=your-project-id
BQ_DATA_PROJECT_ID=your-project-id
BQ_DATASET_ID=forecasting_sticker_sales
```

詳細は以下のセクションを参照してください。

---

## 前提条件

### 必要なもの
- Google Cloud Platform アカウント
- 課金が有効なGCPプロジェクト
- Python 3.10以上
- macOS / Linux / Windows (WSL推奨)

### 有効化が必要なGCP API
- Vertex AI API
- BigQuery API
- Cloud Storage API
- Cloud Build API

---

## 環境構築

### 1. uvのインストール（推奨パッケージマネージャー）

```bash
# macOS / Linux
curl -LsSf https://astral.sh/uv/install.sh | sh

# または Homebrew (macOS)
brew install uv

# Windows (PowerShell)
powershell -c "irm https://astral.sh/uv/install.ps1 | iex"
```

### 2. Google Cloud CLIのインストール

```bash
# macOS
brew install google-cloud-sdk

# Linux
curl https://sdk.cloud.google.com | bash

# インストール後、シェルを再起動
exec -l $SHELL
```

### 3. プロジェクトのクローンとセットアップ

```bash
# リポジトリをクローン（または既存のdata-scienceフォルダをコピー）
cd ~/Desktop
git clone <repository-url> data-science
cd data-science

# Python仮想環境の作成と依存関係のインストール
uv venv
source .venv/bin/activate  # Windows: .venv\Scripts\activate
uv pip install -e .
```

### 4. GCP認証

```bash
# GCPにログイン
gcloud auth login

# アプリケーションデフォルト認証
gcloud auth application-default login

# プロジェクトを設定
gcloud config set project YOUR_PROJECT_ID
```

---

## GCP設定

### 1. 必要なAPIの有効化

```bash
gcloud services enable aiplatform.googleapis.com
gcloud services enable bigquery.googleapis.com
gcloud services enable storage.googleapis.com
gcloud services enable cloudbuild.googleapis.com
```

### 2. プロジェクト番号の確認

```bash
gcloud projects describe YOUR_PROJECT_ID --format="value(projectNumber)"
# 例: 522847804541
```

### 3. Service Account への権限付与

**重要**: Agent Engine Service Accountに必要な権限を付与します。

```bash
# プロジェクト番号を設定（上で取得した値）
export PROJECT_NUMBER=YOUR_PROJECT_NUMBER
export PROJECT_ID=YOUR_PROJECT_ID

# Vertex AI User権限
gcloud projects add-iam-policy-binding ${PROJECT_ID} \
  --member="serviceAccount:service-${PROJECT_NUMBER}@gcp-sa-aiplatform-re.iam.gserviceaccount.com" \
  --role="roles/aiplatform.user"

# BigQuery Data Viewer権限
gcloud projects add-iam-policy-binding ${PROJECT_ID} \
  --member="serviceAccount:service-${PROJECT_NUMBER}@gcp-sa-aiplatform-re.iam.gserviceaccount.com" \
  --role="roles/bigquery.dataViewer"

# BigQuery Job User権限
gcloud projects add-iam-policy-binding ${PROJECT_ID} \
  --member="serviceAccount:service-${PROJECT_NUMBER}@gcp-sa-aiplatform-re.iam.gserviceaccount.com" \
  --role="roles/bigquery.jobUser"
```

### 4. GCSバケットの作成（オプション）

```bash
# Staging用バケット（自動作成されますが、事前に作成も可能）
gsutil mb -l us-central1 gs://${PROJECT_ID}-adk-staging
```

---

## 環境変数の設定

### .envファイルの編集

プロジェクトルートの`.env`ファイルを編集します：

```bash
# .env ファイル

# ===== 必須設定 =====
GOOGLE_GENAI_USE_VERTEXAI=1
GOOGLE_CLOUD_PROJECT=YOUR_PROJECT_ID        # ← 変更必須
GOOGLE_CLOUD_LOCATION=us-central1           # ← us-central1固定（Extension対応リージョン）

# ===== BigQuery設定 =====
BQ_COMPUTE_PROJECT_ID=YOUR_PROJECT_ID       # ← 変更必須
BQ_DATA_PROJECT_ID=YOUR_PROJECT_ID          # ← 変更必須
BQ_DATASET_ID=YOUR_DATASET_ID               # ← 変更必須（BigQueryデータセット名）
BQ_NL2SQL_METHOD=BASELINE

# ===== BQML RAG設定（オプション） =====
# RAG Corpusを使用する場合のみ設定
# BQML_RAG_CORPUS_NAME=projects/PROJECT_NUMBER/locations/REGION/ragCorpora/CORPUS_ID

# ===== モデル設定 =====
ROOT_AGENT_MODEL=gemini-2.5-pro
ANALYTICS_AGENT_MODEL=gemini-2.5-pro
BIGQUERY_AGENT_MODEL=gemini-2.5-pro
BASELINE_NL2SQL_MODEL=gemini-2.5-pro
CHASE_NL2SQL_MODEL=gemini-2.5-pro
BQML_AGENT_MODEL=gemini-2.5-pro
```

### 変更が必要な項目まとめ

| 項目 | 説明 | 例 |
|------|------|-----|
| `GOOGLE_CLOUD_PROJECT` | GCPプロジェクトID | `my-project-123` |
| `BQ_COMPUTE_PROJECT_ID` | BigQueryの計算プロジェクト | `my-project-123` |
| `BQ_DATA_PROJECT_ID` | BigQueryのデータプロジェクト | `my-project-123` |
| `BQ_DATASET_ID` | 分析対象のBigQueryデータセット | `my_dataset` |

---

## デプロイ実行

### Step 1: ローカルでテスト（推奨）

デプロイ前に必ずローカルでテストしてください：

```bash
cd /path/to/data-science
source .venv/bin/activate

# ADK Webインターフェースを起動
adk web data_science
```

ブラウザで `http://localhost:8000` を開き、動作確認：
- 「BigQueryのテーブル一覧を教えて」
- CSVファイルをアップロードして分析

**注意**: 初回起動時は Code Interpreter Extension が自動作成されるため、10-30秒かかります。

---

### Step 2: Code Interpreter Extension の設定（オプション・推奨）

起動を高速化するため、作成された Extension を再利用する設定を行います。

#### 1. Extension ID を確認

GCPコンソールで確認：
```
https://console.cloud.google.com/vertex-ai/extensions?project=YOUR_PROJECT_ID
```

または、ローカルテスト後にコンソールで確認し、表示された「拡張機能ID」をメモ。

#### 2. .env に設定

```bash
# Code Interpreter Extension（起動高速化）
CODE_INTERPRETER_EXTENSION_NAME=projects/PROJECT_NUMBER/locations/us-central1/extensions/EXTENSION_ID
```

例：
```bash
CODE_INTERPRETER_EXTENSION_NAME=projects/522847804541/locations/us-central1/extensions/4141661908702855168
```

| 設定 | 起動速度 | Extension数 |
|------|----------|-------------|
| 未設定 | 遅い（10-30秒） | 毎回増える |
| 設定済み | 速い（数秒） | 1つを再利用 |

---

### Step 3: Agent Engine へデプロイ

#### 方法1: deploy.shスクリプトを使用（推奨）

まず、`deploy.sh`を編集して自分の環境に合わせます：

```bash
# deploy.sh の設定部分を編集
PROJECT_ID="YOUR_PROJECT_ID"              # ← 変更
REGION="us-central1"                       # ← 固定
STAGING_BUCKET="gs://YOUR_PROJECT_ID-adk-staging"  # ← 変更
```

実行：

```bash
cd /path/to/data-science
chmod +x deploy.sh
./deploy.sh
```

#### 方法2: ADK CLIを直接使用

```bash
cd /path/to/data-science

adk deploy agent_engine \
  --project YOUR_PROJECT_ID \
  --region us-central1 \
  --staging_bucket gs://YOUR_PROJECT_ID-adk-staging \
  --display_name "data-science-agent" \
  --env_file .env \
  data_science
```

### デプロイ成功時の出力

```
AgentEngine created. Resource name: projects/PROJECT_NUMBER/locations/us-central1/reasoningEngines/XXXXXXXXXX
```

**重要**: この `reasoningEngines/XXXXXXXXXX` の部分（Agent ID）をメモしておいてください。

---

### Step 4: デプロイ後の管理

#### デプロイ済みエージェントの一覧確認

```bash
gcloud ai reasoning-engines list \
  --project=YOUR_PROJECT_ID \
  --region=us-central1
```

#### エージェントの詳細確認

```bash
gcloud ai reasoning-engines describe AGENT_ID \
  --project=YOUR_PROJECT_ID \
  --region=us-central1
```

#### エージェントの削除

```bash
gcloud ai reasoning-engines delete AGENT_ID \
  --project=YOUR_PROJECT_ID \
  --region=us-central1
```

#### エージェントの更新（再デプロイ）

コードを変更した場合は、再度デプロイコマンドを実行します。
同じ `--display_name` で実行すると、新しいエージェントが作成されます（上書きではない）。

```bash
# 古いエージェントを削除してから再デプロイ
gcloud ai reasoning-engines delete OLD_AGENT_ID \
  --project=YOUR_PROJECT_ID \
  --region=us-central1

# 再デプロイ
./deploy.sh
```

---

### コマンドまとめ

| 操作 | コマンド |
|------|----------|
| ローカルテスト | `adk web data_science` |
| デプロイ | `./deploy.sh` または `adk deploy agent_engine ...` |
| 一覧確認 | `gcloud ai reasoning-engines list ...` |
| 詳細確認 | `gcloud ai reasoning-engines describe AGENT_ID ...` |
| 削除 | `gcloud ai reasoning-engines delete AGENT_ID ...` |

---

## 動作確認

### 1. Pythonでテスト

```python
import vertexai
from vertexai import agent_engines

# 初期化
vertexai.init(project="YOUR_PROJECT_ID", location="us-central1")

# エージェントを取得
agent = agent_engines.get("projects/PROJECT_NUMBER/locations/us-central1/reasoningEngines/AGENT_ID")

# クエリを実行
response = agent.query(input="BigQueryのテーブル一覧を教えて")
print(response)
```

### 2. ローカルでテスト（デプロイ前）

```bash
cd /path/to/data-science
source .venv/bin/activate
export $(cat .env | xargs)

# ADK Webインターフェース
adk web data_science

# またはCLI
adk run data_science
```

### 3. Cloud Consoleで確認

https://console.cloud.google.com/vertex-ai/agent-engine?project=YOUR_PROJECT_ID

---

## トラブルシューティング

### よくあるエラーと解決策

#### 1. Extension service is not available in region

```
Error: Extension service is not available in region: asia-northeast1
```

**解決策**: `us-central1` リージョンを使用してください。Code Interpreter Extensionは`us-central1`でのみ利用可能です。

#### 2. Permission denied on BigQuery

```
Error: Permission bigquery.tables.list denied on dataset
```

**解決策**: 
```bash
gcloud projects add-iam-policy-binding PROJECT_ID \
  --member="serviceAccount:service-PROJECT_NUMBER@gcp-sa-aiplatform-re.iam.gserviceaccount.com" \
  --role="roles/bigquery.dataViewer"
```

#### 3. Missing environment variable

```
Error: Missing environment variable: BQ_DATASET_ID
```

**解決策**: `.env`ファイルに必要な環境変数を設定し、`--env_file .env`オプションを使用してデプロイ。

#### 4. No module named 'toolbox_core'

**解決策**: `data_science/requirements.txt`に`toolbox-core>=0.3.0`が含まれていることを確認。

#### 5. aiplatform.extensions.import denied

```
Error: Permission 'aiplatform.extensions.import' denied
```

**解決策**:
```bash
gcloud projects add-iam-policy-binding PROJECT_ID \
  --member="serviceAccount:service-PROJECT_NUMBER@gcp-sa-aiplatform-re.iam.gserviceaccount.com" \
  --role="roles/aiplatform.user"
```

### ログの確認方法

```bash
# 特定のReasoning Engineのログを確認
gcloud logging read 'resource.type="aiplatform.googleapis.com/ReasoningEngine" AND resource.labels.reasoning_engine_id="AGENT_ID" AND severity>=ERROR' \
  --project=YOUR_PROJECT_ID \
  --limit=10 \
  --format="value(textPayload)"
```

---

## エージェントの機能

### 概要

Data Science Agentは、以下のサブエージェントで構成されるマルチエージェントシステムです：

```
root_agent
├── bigquery_agent     # BigQueryデータの分析・クエリ
├── bqml_agent         # BigQuery MLモデルの操作
├── analytics_agent    # Code Interpreterによるデータ分析
└── alloydb_agent      # AlloyDBデータベース操作（オプション）
```

### できること

| 機能 | 説明 | 例 |
|------|------|-----|
| **BigQueryクエリ** | 自然言語からSQLを生成・実行 | 「売上トップ10の商品を教えて」 |
| **データ分析** | PythonコードでCSV/Excelを分析 | 「このCSVの統計情報を出して」 |
| **可視化** | matplotlib/seabornでグラフ作成 | 「月別売上の推移をグラフにして」 |
| **ML予測** | BigQuery MLモデルで予測 | 「来月の売上を予測して」 |
| **スキーマ理解** | テーブル構造の説明 | 「このデータセットの構造を教えて」 |

### サポートされるファイル形式（Analytics Agent）

- CSV
- Excel (.xlsx, .xls)
- JSON
- Parquet

---

## BigQueryサンプルデータのセットアップ

### 付属のサンプルデータを使う場合

プロジェクトには「Forecasting Sticker Sales」というサンプルデータセットが含まれています。

#### サンプルデータの内容

| テーブル | 行数 | 説明 |
|---------|------|------|
| `train` | 約23万行 | 学習用データ（2017-2020年の売上データ） |
| `test` | 約7万行 | テスト用データ（2021年の売上データ） |

**カラム構成:**
- `id`: レコードID
- `date`: 日付
- `country`: 国名
- `store`: 店舗名
- `product`: 商品名
- `num_sold`: 販売数

#### 1. 環境変数を設定

`.env` ファイルに以下を設定：

```bash
BQ_COMPUTE_PROJECT_ID=your-project-id
BQ_DATA_PROJECT_ID=your-project-id
BQ_DATASET_ID=forecasting_sticker_sales
```

#### 2. サンプルデータをBigQueryにロード

**方法A: シェルスクリプトを使用（推奨）**

```bash
cd /path/to/data-science
chmod +x setup_sample_data.sh
./setup_sample_data.sh
```

**方法B: Pythonスクリプトを使用**

```bash
cd /path/to/data-science
source .venv/bin/activate
python3 data_science/utils/create_bq_table.py
```

このスクリプトは以下を実行します：
- `forecasting_sticker_sales` データセットを作成
- `train` テーブルをロード（学習用データ）
- `test` テーブルをロード（テスト用データ）

#### 3. 手動でサンプルデータをアップロードする場合

スクリプトが動作しない場合は、手動でアップロードできます：

```bash
# 1. データセットを作成
bq mk --dataset your-project-id:forecasting_sticker_sales

# 2. trainテーブルをアップロード
bq load --source_format=CSV --autodetect \
  your-project-id:forecasting_sticker_sales.train \
  data_science/utils/data/train.csv

# 3. testテーブルをアップロード
bq load --source_format=CSV --autodetect \
  your-project-id:forecasting_sticker_sales.test \
  data_science/utils/data/test.csv
```

#### 4. Cloud Consoleからアップロード（GUI）

1. [BigQuery Console](https://console.cloud.google.com/bigquery) を開く
2. プロジェクトを選択
3. 「データセットを作成」→ 名前: `forecasting_sticker_sales`
4. データセットを選択 →「テーブルを作成」
5. ソース: 「アップロード」を選択
6. ファイル: `data_science/utils/data/train.csv` を選択
7. テーブル名: `train`
8. 「テーブルを作成」をクリック
9. 同様に `test.csv` もアップロード

#### 5. データセット設定ファイル

`data_science/forecasting_sticker_sales_dataset_config.json` にデータセットの説明が含まれています。

---

### 自分のBigQueryデータを使う場合

#### 1. 環境変数を設定

`.env` ファイルを編集：

```bash
BQ_COMPUTE_PROJECT_ID=your-project-id
BQ_DATA_PROJECT_ID=your-project-id      # データがあるプロジェクト
BQ_DATASET_ID=your_dataset_name          # 使用するデータセット名
```

#### 2. データセット設定ファイルを編集

`data_science/forecasting_sticker_sales_dataset_config.json` を編集：

```json
{
  "datasets": [
    {
      "type": "bigquery",
      "name": "your_dataset_name",
      "description": "データセットの説明。エージェントがこの説明を参考にしてクエリを生成します。"
    }
  ]
}
```

**ポイント**: `description` フィールドは重要です。エージェントがどのようなデータがあるか理解するために使用します。具体的に書くほど精度が上がります。

#### 3. 別プロジェクトのBigQueryを使う場合

```bash
# データが別プロジェクトにある場合
BQ_DATA_PROJECT_ID=data-project-id       # データがあるプロジェクト
BQ_COMPUTE_PROJECT_ID=compute-project-id # クエリを実行するプロジェクト
```

**注意**: 別プロジェクトのデータを使う場合は、Agent Engine Service Accountにそのプロジェクトへのアクセス権限も付与する必要があります。

---

## Analytics専用モード（BigQuery不要）

BigQueryを使用せず、ファイル分析機能（CSV、Excel等）のみを使用したい場合は、Analytics専用モードで起動できます。

### 設定方法

#### 1. Analytics専用の設定ファイルを使用

プロジェクトには `data_science/analytics_only_config.json` が含まれています：

```json
{
  "datasets": []
}
```

#### 2. 環境変数で設定ファイルを指定

`.env` ファイルに以下を追加：

```bash
# Analytics専用モード
DATASET_CONFIG_FILE=data_science/analytics_only_config.json
```

または、起動時に環境変数を設定：

```bash
export DATASET_CONFIG_FILE=data_science/analytics_only_config.json
adk web data_science
```

### Analytics専用モードでできること

| 機能 | 対応 |
|------|------|
| CSVファイル分析 | ✅ |
| Excelファイル分析 | ✅（Gemini Enterprise環境） |
| JSONファイル分析 | ✅ |
| Pythonコード実行 | ✅ |
| matplotlib/seabornグラフ | ✅ |
| BigQueryクエリ | ❌ |
| BigQuery ML | ❌ |

### ユースケース

- BigQueryを使わないプロジェクト
- ローカルファイルの分析のみ行いたい場合
- 開発・テスト環境でBQ設定を省略したい場合

---

## 参考リンク

- [Google ADK Documentation](https://google.github.io/adk-docs/)
- [Vertex AI Agent Engine](https://cloud.google.com/vertex-ai/docs/agent-engine)
- [BigQuery ML](https://cloud.google.com/bigquery/docs/bqml-introduction)

---

## クイックスタートチェックリスト

### 初回セットアップ
```
□ uv がインストールされている
□ gcloud CLI がインストールされている
□ gcloud auth login を実行した
□ gcloud auth application-default login を実行した
□ 必要なAPIを有効化した
□ ./setup_permissions.sh を実行した（権限付与）
□ ./setup_sample_data.sh を実行した（サンプルデータ作成）
```

### 環境設定
```
□ .envファイルを編集した
  □ GOOGLE_CLOUD_PROJECT
  □ GOOGLE_CLOUD_LOCATION=us-central1
  □ BQ_DATASET_ID
□ BigQueryにデータがある（またはAnalytics専用モード）
```

### ローカルテスト
```
□ adk web data_science で起動確認
□ BigQueryクエリが動作する
□ ファイルアップロード分析が動作する
□ CODE_INTERPRETER_EXTENSION_NAME を設定（オプション・起動高速化）
```

### デプロイ
```
□ deploy.shの設定を変更した（PROJECT_ID等）
□ ./deploy.sh を実行した
□ Agent ID をメモした
□ GCPコンソールでエージェントを確認した
```

---

## スクリプト一覧

| スクリプト | 説明 | 実行タイミング |
|-----------|------|---------------|
| `setup_permissions.sh` | Agent Engine Service Accountに権限付与 | 初回のみ |
| `setup_sample_data.sh` | BigQueryにサンプルデータをロード | 初回のみ |
| `deploy.sh` | Agent Engineへデプロイ | デプロイ時 |

### setup_permissions.sh

Agent Engine が使用するService Accountに以下の権限を付与します：

- `roles/aiplatform.user` - Code Interpreter Extension 作成
- `roles/bigquery.dataViewer` - BigQuery データ読み取り
- `roles/bigquery.jobUser` - BigQuery クエリ実行

```bash
./setup_permissions.sh
```

### setup_sample_data.sh

Forecasting Sticker Sales サンプルデータセットをBigQueryにロードします：

- `forecasting_sticker_sales.train` - 学習用データ（約23万行）
- `forecasting_sticker_sales.test` - テスト用データ（約7万行）

```bash
./setup_sample_data.sh
```

### deploy.sh

エージェントをVertex AI Agent Engineにデプロイします：

```bash
./deploy.sh
```

**注意**: 実行前に `deploy.sh` 内の `PROJECT_ID` を編集してください。
