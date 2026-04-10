# n8n-playground

## 概要

n8n + PostgreSQL の最小 Docker Compose 構成です。学習・PoC を目的としたローカル環境で、本番運用は想定していません。次のステップとして本番相当に拡張するための拡張ポイントも後述します。

## 前提条件

- Docker と Docker Compose がインストール済みであること
- ホストのポート `5678` が空いていること
- `openssl` が利用できること（秘密情報の生成に使用）

## セットアップ手順

1. テンプレートから `.env` を作成

   ```sh
   cp .env.example .env
   ```

2. `.env` のパスワードと暗号化キーを生成して設定

   ```sh
   # PostgreSQL パスワード
   openssl rand -base64 24

   # n8n 暗号化キー（必ず 64 文字の hex）
   openssl rand -hex 32
   ```

   生成した値を `.env` の `POSTGRES_PASSWORD` と `N8N_ENCRYPTION_KEY` に貼り付けます。

3. コンテナを起動

   ```sh
   docker compose up -d
   ```

4. マイグレーション完了を確認

   ```sh
   docker compose logs -f
   ```

   `Editor is now accessible via:` のようなログが出れば OK です。

5. ブラウザで `http://localhost:5678` にアクセスし、オーナーアカウントを作成します。

## 基本操作

| 操作 | コマンド |
| --- | --- |
| 停止 | `docker compose stop` |
| 再開 | `docker compose up -d` |
| ログ | `docker compose logs -f n8n` |
| 更新 | `docker compose pull n8n && docker compose up -d --no-deps n8n` |
| バックアップ | `./backup.sh` |

バックアップは `./backups/` 配下に PostgreSQL ダンプと n8n データボリュームの tar.gz を出力し、30 日以上前のファイルを自動削除します。

## 拡張ポイント（次のステップ）

現状は学習用の最小構成です。以下が典型的な拡張候補です。

- **HTTPS 化**: リバースプロキシに Caddy か Nginx を置き、Let's Encrypt で証明書を自動発行。公開用途や Webhook を外部から受ける場合に必須。
- **Ollama 追加**: ローカル LLM をコンテナとして追加し、n8n の HTTP ノードから推論を呼び出す構成。オフライン・プライバシー重視の AI ワークフロー向け。
- **Qdrant 追加**: ベクトルデータベースを追加して RAG（検索拡張生成）パイプラインを構築。埋め込み保存・類似検索を n8n 内で完結可能。
- **Redis 追加**: n8n を Queue mode に切り替えるためのブローカー。ワーカーを水平スケールし、大量の実行や長時間ジョブに対応。

## ⚠️ `N8N_ENCRYPTION_KEY` についての重要な警告

`N8N_ENCRYPTION_KEY` は n8n に保存されるすべての **API キー・OAuth トークン・Basic 認証情報** の暗号化に使用されます。

- **鍵を失うと、保存済みの認証情報はすべて復号不能になります**（ワークフローだけが残り、接続が全滅します）。
- **鍵を変更しても同じ結果になります**。既存の暗号化データは新しい鍵では復号できません。
- `.env` ファイルは **Git 管理外**（`.gitignore` 済み）のため、別途安全な場所にバックアップしてください（パスワードマネージャ、秘密管理サービスなど）。
- バックアップ時は **`.env` と `backup.sh` の出力物をセット**で保管することを強く推奨します。片方だけでは復元できません。

## ファイル構成

```
.
├── .env.example       # 環境変数テンプレート
├── .env               # 実際の秘密情報（Git 管理外）
├── .gitignore
├── docker-compose.yml # n8n + PostgreSQL の Compose 定義
├── backup.sh          # バックアップスクリプト
└── README.md
```
