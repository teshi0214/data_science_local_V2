#!/bin/bash
# setup_sample_data.sh - BigQueryサンプルデータセットアップスクリプト
#
# Forecasting Sticker Sales サンプルデータをBigQueryにロードします。
# 初回セットアップ時に一度だけ実行してください。

set -e

# ============================================
# 🔧 設定セクション - ここを編集してください
# ============================================
PROJECT_ID="agent-vi-473112"              # ← GCPプロジェクトID
DATASET_ID="forecasting_sticker_sales"    # ← データセット名
LOCATION="US"                              # ← データセットのロケーション
# ============================================

# スクリプトのディレクトリを取得
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="${SCRIPT_DIR}/data_science/utils/data"

# 色付きログ
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  BigQuery Sample Data Setup${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "Project ID:  ${YELLOW}${PROJECT_ID}${NC}"
echo -e "Dataset ID:  ${YELLOW}${DATASET_ID}${NC}"
echo -e "Location:    ${YELLOW}${LOCATION}${NC}"
echo ""

# データファイルの存在確認
if [ ! -f "${DATA_DIR}/train.csv" ]; then
    echo -e "${RED}Error: train.csv not found at ${DATA_DIR}${NC}"
    exit 1
fi

if [ ! -f "${DATA_DIR}/test.csv" ]; then
    echo -e "${RED}Error: test.csv not found at ${DATA_DIR}${NC}"
    exit 1
fi

echo -e "${BLUE}[1/3] Creating dataset...${NC}"

# データセットが存在するか確認
if bq show --project_id=${PROJECT_ID} ${DATASET_ID} > /dev/null 2>&1; then
    echo -e "  ${YELLOW}Dataset already exists, skipping creation${NC}"
else
    bq mk --project_id=${PROJECT_ID} --location=${LOCATION} --dataset ${DATASET_ID}
    echo -e "  ${GREEN}✓${NC} Dataset created"
fi

echo -e "${BLUE}[2/3] Loading train table...${NC}"

# trainテーブルが存在するか確認
if bq show --project_id=${PROJECT_ID} ${DATASET_ID}.train > /dev/null 2>&1; then
    echo -e "  ${YELLOW}Table 'train' already exists. Overwrite? (y/N)${NC}"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        bq rm -f --project_id=${PROJECT_ID} ${DATASET_ID}.train
    else
        echo -e "  ${YELLOW}Skipping train table${NC}"
    fi
fi

if ! bq show --project_id=${PROJECT_ID} ${DATASET_ID}.train > /dev/null 2>&1; then
    bq load \
        --project_id=${PROJECT_ID} \
        --source_format=CSV \
        --autodetect \
        ${DATASET_ID}.train \
        "${DATA_DIR}/train.csv"
    echo -e "  ${GREEN}✓${NC} train table loaded"
fi

echo -e "${BLUE}[3/3] Loading test table...${NC}"

# testテーブルが存在するか確認
if bq show --project_id=${PROJECT_ID} ${DATASET_ID}.test > /dev/null 2>&1; then
    echo -e "  ${YELLOW}Table 'test' already exists. Overwrite? (y/N)${NC}"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        bq rm -f --project_id=${PROJECT_ID} ${DATASET_ID}.test
    else
        echo -e "  ${YELLOW}Skipping test table${NC}"
    fi
fi

if ! bq show --project_id=${PROJECT_ID} ${DATASET_ID}.test > /dev/null 2>&1; then
    bq load \
        --project_id=${PROJECT_ID} \
        --source_format=CSV \
        --autodetect \
        ${DATASET_ID}.test \
        "${DATA_DIR}/test.csv"
    echo -e "  ${GREEN}✓${NC} test table loaded"
fi

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Sample data setup complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "Tables created:"
echo -e "  - ${BLUE}${PROJECT_ID}.${DATASET_ID}.train${NC}"
echo -e "  - ${BLUE}${PROJECT_ID}.${DATASET_ID}.test${NC}"
echo ""
echo -e "Verify in BigQuery Console:"
echo -e "  ${YELLOW}https://console.cloud.google.com/bigquery?project=${PROJECT_ID}${NC}"
echo ""
echo -e "Next steps:"
echo -e "  1. Update .env: ${YELLOW}BQ_DATASET_ID=${DATASET_ID}${NC}"
echo -e "  2. Run: ${YELLOW}adk web data_science${NC}"
