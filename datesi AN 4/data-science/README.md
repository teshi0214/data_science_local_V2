# Data Science Agent (Analytics Only)

Google ADK を使用したデータ分析エージェント（Analytics専用版）

## 機能

- CSVファイル分析
- Excelファイル分析
- JSONファイル分析
- Pythonコード実行（pandas, numpy, matplotlib, seaborn, scikit-learn）
- データ可視化

## セットアップ

```bash
# 仮想環境の作成
uv venv
source .venv/bin/activate

# 依存関係のインストール
uv pip install -e .

# 環境変数の設定
cp .env.example .env
# .env を編集

# ローカル起動
adk web data_science
```

## 詳細

詳しくは [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) を参照してください。
