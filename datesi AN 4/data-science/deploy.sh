#!/bin/bash
# deploy.sh - Analytics-only Agent Deployment Script
# 
# 使い方:
#   1. 下記の設定セクションを自分の環境に合わせて編集
#   2. chmod +x deploy.sh
#   3. ./deploy.sh

set -e  # エラー時に停止

# ============================================
# 🔧 設定セクション - ここを編集してください
# ============================================
PROJECT_ID="agent-vi-473112"              # ← GCPプロジェクトID
REGION="us-central1"                       # ← 固定（Extension対応リージョン）
STAGING_BUCKET="gs://${PROJECT_ID}-adk-staging"
DISPLAY_NAME="analytics-agent"
AGENT_DIR="data_science"
# ============================================

# 色付きログ
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Analytics Agent Deployment${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "Project:  ${YELLOW}${PROJECT_ID}${NC}"
echo -e "Region:   ${YELLOW}${REGION}${NC}"
echo -e "Bucket:   ${YELLOW}${STAGING_BUCKET}${NC}"
echo ""

# .envファイルの確認
if [ -f ".env" ]; then
    echo -e "${GREEN}✓ .env file found${NC}"
    set -a
    source .env
    set +a
else
    echo -e "${RED}✗ Error: .env file not found${NC}"
    echo -e "  Please create .env file."
    exit 1
fi

# 必須環境変数のチェック（Analytics専用は最小限）
echo -e "${BLUE}Checking required environment variables...${NC}"
REQUIRED_VARS=("GOOGLE_CLOUD_PROJECT" "GOOGLE_CLOUD_LOCATION")
MISSING_VARS=()

for var in "${REQUIRED_VARS[@]}"; do
    if [ -z "${!var}" ]; then
        MISSING_VARS+=("$var")
    fi
done

if [ ${#MISSING_VARS[@]} -ne 0 ]; then
    echo -e "${RED}✗ Missing required environment variables:${NC}"
    for var in "${MISSING_VARS[@]}"; do
        echo -e "  - ${var}"
    done
    exit 1
fi

echo -e "${GREEN}✓ All required environment variables set${NC}"
echo ""

# デプロイ実行
echo -e "${GREEN}Starting deployment...${NC}"
echo -e "${YELLOW}This may take 3-5 minutes...${NC}"
echo ""

adk deploy agent_engine \
  --project ${PROJECT_ID} \
  --region ${REGION} \
  --staging_bucket ${STAGING_BUCKET} \
  --display_name "${DISPLAY_NAME}" \
  --env_file .env \
  ${AGENT_DIR}

DEPLOY_STATUS=$?

echo ""
if [ $DEPLOY_STATUS -eq 0 ]; then
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}  ✓ Deployment Successful!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo -e "View in console:"
    echo -e "${BLUE}https://console.cloud.google.com/vertex-ai/agent-engine?project=${PROJECT_ID}${NC}"
else
    echo -e "${RED}========================================${NC}"
    echo -e "${RED}  ✗ Deployment Failed${NC}"
    echo -e "${RED}========================================${NC}"
    echo ""
    echo -e "Check logs at:"
    echo -e "${BLUE}https://console.cloud.google.com/logs/query?project=${PROJECT_ID}${NC}"
    exit 1
fi
