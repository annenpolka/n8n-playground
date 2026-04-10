#!/usr/bin/env bash
# n8n + PostgreSQL バックアップスクリプト
#
# 処理内容:
#   1. PostgreSQL のダンプ（pg_dump）をタイムスタンプ付きファイルに保存
#   2. n8n データボリュームを tar.gz でアーカイブ
#   3. 30日以上前のバックアップを自動削除
#
# 前提: docker compose がこのディレクトリで up 済みであること

set -euo pipefail

# スクリプト自身のディレクトリに移動（cron などから呼ばれても動くように）
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# .env を読み込み（POSTGRES_USER / POSTGRES_DB を取得）
if [ -f .env ]; then
  set -a
  # shellcheck disable=SC1091
  source .env
  set +a
else
  echo "ERROR: .env が見つかりません" >&2
  exit 1
fi

# バックアップ出力先
BACKUP_DIR="${BACKUP_DIR:-./backups}"
mkdir -p "$BACKUP_DIR"

# n8n データボリュームの実名
# Docker Compose のプロジェクト名（デフォルトはカレントディレクトリ名）がプレフィックスに付く
# 実環境で確認したい場合は `docker volume ls | grep n8n_data` を実行すること
N8N_VOLUME="${N8N_VOLUME:-n8n-playground_n8n_data}"

TIMESTAMP="$(date +%Y%m%d_%H%M%S)"

echo "[1/3] PostgreSQL をダンプ中..."
PG_DUMP_FILE="$BACKUP_DIR/postgres_${TIMESTAMP}.sql"
docker compose exec -T postgres pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB" > "$PG_DUMP_FILE"
echo "  -> $PG_DUMP_FILE"

echo "[2/3] n8n データボリュームをアーカイブ中..."
N8N_ARCHIVE="n8n_data_${TIMESTAMP}.tar.gz"
# alpine の一時コンテナでボリュームをマウントし、ホスト側の $BACKUP_DIR に tar.gz を出力
docker run --rm \
  -v "${N8N_VOLUME}:/data:ro" \
  -v "$(pwd)/${BACKUP_DIR}:/backup" \
  alpine \
  tar czf "/backup/${N8N_ARCHIVE}" -C /data .
echo "  -> $BACKUP_DIR/$N8N_ARCHIVE"

echo "[3/3] 30日より古いバックアップを削除中..."
find "$BACKUP_DIR" -type f \( -name 'postgres_*.sql' -o -name 'n8n_data_*.tar.gz' \) -mtime +30 -print -delete

echo "バックアップ完了: $BACKUP_DIR"
