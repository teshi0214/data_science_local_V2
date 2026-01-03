#!/bin/bash
# setup_permissions.sh - GCP権限設定スクリプト
#
# Agent Engine Service Accountに必要な権限を付与します。
# デプロイ前に一度だけ実行してください。

set -e

# ============================================
# 🔧 設定セクション - ここを編集してください
# ============================================
PROJECT_ID="agent-vi-473112"              # ← GCPプロジェクトID
# ============================================

# 色付きログ
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  GCP Permission Setup${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# プロジェクト番号を取得
echo -e "${BLUE}Getting project number...${NC}"
PROJECT_NUMBER=$(gcloud projects describe ${PROJECT_ID} --format="value(projectNumber)")

if [ -z "$PROJECT_NUMBER" ]; then
    echo -e "${RED}Error: Could not get project number. Make sure you're authenticated.${NC}"
    echo "Run: gcloud auth login"
    exit 1
fi

echo -e "Project ID:     ${YELLOW}${PROJECT_ID}${NC}"
echo -e "Project Number: ${YELLOW}${PROJECT_NUMBER}${NC}"
echo ""

SERVICE_ACCOUNT="serviceAccount:service-${PROJECT_NUMBER}@gcp-sa-aiplatform-re.iam.gserviceaccount.com"

echo -e "${BLUE}Granting permissions to Agent Engine Service Account...${NC}"
echo ""

# 1. Vertex AI User
echo -e "  [1/3] roles/aiplatform.user..."
gcloud projects add-iam-policy-binding ${PROJECT_ID} \
  --member="${SERVICE_ACCOUNT}" \
  --role="roles/aiplatform.user" \
  --quiet > /dev/null 2>&1
echo -e "  ${GREEN}✓${NC} roles/aiplatform.user"

# 2. BigQuery Data Viewer
echo -e "  [2/3] roles/bigquery.dataViewer..."
gcloud projects add-iam-policy-binding ${PROJECT_ID} \
  --member="${SERVICE_ACCOUNT}" \
  --role="roles/bigquery.dataViewer" \
  --quiet > /dev/null 2>&1
echo -e "  ${GREEN}✓${NC} roles/bigquery.dataViewer"

# 3. BigQuery Job User
echo -e "  [3/3] roles/bigquery.jobUser..."
gcloud projects add-iam-policy-binding ${PROJECT_ID} \
  --member="${SERVICE_ACCOUNT}" \
  --role="roles/bigquery.jobUser" \
  --quiet > /dev/null 2>&1
echo -e "  ${GREEN}✓${NC} roles/bigquery.jobUser"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ All permissions granted!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "Service Account: ${BLUE}${SERVICE_ACCOUNT}${NC}"
echo ""
echo -e "Granted roles:"
echo -e "  - roles/aiplatform.user (Extension作成)"
echo -e "  - roles/bigquery.dataViewer (データ読み取り)"
echo -e "  - roles/bigquery.jobUser (クエリ実行)"
echo ""
echo -e "Next step: Run ${YELLOW}./deploy.sh${NC} to deploy the agent."
