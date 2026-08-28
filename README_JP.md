# herdr-google-gmail

`herdr-google-gmail` は、ターミナルワークスペースツールである [herdr](https://herdr.dev/) 用の Gmail 連携プラグインです。`fzf` と [gogcli](https://github.com/steipete/gogcli)（Google Workspace CLI）を駆使した TUI パネルを提供し、受信トレイの閲覧やメール操作（既読化、ブラウザ起動、アーカイブ、ゴミ箱への移動など）を行えます。また、バックグラウンドでのメール監視と新着通知デーモンも搭載しています。

## 主な機能

- **受信トレイ閲覧 (TUI)**: `fzf` のインターフェース上で受信トレイ（直近30件）をブラウズ。`●`マークで未読メールを明示。
- **自動既読化**: メールをリストから選択（Enterキー）した瞬間に自動で既読にします。詳細から戻ると一覧表示にも即座に反映されます。
- **手動リロード**: `Ctrl-R` で受信トレイのメールを再読込。
- **メール詳細プレビュー**: `fzf` のプレビューウィンドウにメールの送信者、宛先、件名、および適切に改行や余白がフォーマットされた本文テキストを表示。
- **メールアクション**:
  - **Open in Browser** (ブラウザで開く): メールをWebブラウザで直接開きます。
  - **Archive** (アーカイブ): メールスレッドを受信トレイから取り除き、アーカイブします。
  - **Trash** (ゴミ箱に移動): メールをゴミ箱（Trash）へ送る。
- **バックグラウンド監視 ＆ 新着通知**:
  - バックグラウンドで15分（デフォルト）周期でメールチェックを行い、新しい未読メールが届いた場合は `herdr` のポップアップ通知で知らせます。
  - パネルを開いたタイミングで監視デーモンが起動していなければ、自動的に裏で起動します。

## 動作要件

本プラグインを動作させるには、以下のツールが事前にシステムにインストールされ、`PATH` が通っている必要があります。

1. **[herdr](https://herdr.dev/)** (v0.7.0 以上)
2. **[fzf](https://github.com/junegunn/fzf)**
3. **[jq](https://jqlang.github.io/jq/)**
4. **[gogcli (gog)](https://github.com/steipete/gogcli)**
   - インストール後、Google アカウントとの認証設定を完了させ、`gog gmail messages search "label:INBOX" --max 1` が単体で動作する状態にしてください。
5. **Python 3** (メールのテキスト整形処理用)

## インストール方法

### GitHub からインストールする場合

```bash
herdr plugin install Tomatio13/herdr-google-gmail
```

### ローカル開発用にインストール（リンク）する場合

リポジトリをクローンしたのち、`herdr` にディレクトリをリンクさせます。

```bash
git clone https://github.com/Tomatio13/herdr-google-gmail.git
cd herdr-google-gmail
chmod +x scripts/*.sh scripts/*.py
herdr plugin link $(pwd)
```

## 設定方法

キーボードショートカットで Gmail パネルを簡単にトグル（開閉）できるように、`config.toml`（通常は `~/.config/herdr/config.toml`）に以下のキーバインドを設定することをおすすめします。

```toml
[[keys.command]]
key = "prefix+shift+m"
type = "plugin_action"
command = "herdr-google-gmail.open-google-gmail"
description = "Open Gmail Panel"
```

上記の設定を行うことで、設定したキー（例: `prefix` のあとに `Shift+M`）を押すだけで Gmail パネルが現在のタブの右側にスプリットペインとして起動します。すでに開いている場合は、そのペインへフォーカスするか、フォーカス中なら閉じます。

Herdrは、呼び出し元ペインの作業ディレクトリでGmailパネルを起動する場合があります。本プラグインはHerdrが提供する環境変数 `HERDR_PLUGIN_ROOT` からスクリプトの絶対パスを解決するため、このリポジトリ以外のワークスペースからでもキーバインドを実行できます。

## カスタマイズ

バックグラウンド監視のチェック間隔（秒数）を変更したい場合は、Herdr の起動前に環境変数 `HERDR_GMAIL_CHECK_INTERVAL` を設定してください。`60` 以上の整数を指定する必要があり、デフォルトは `900`（15分）です。

例 (5分に変更):
```bash
export HERDR_GMAIL_CHECK_INTERVAL=300
```

## プラグインの構成

- [herdr-plugin.toml](herdr-plugin.toml): プラグインのメタデータ、ペイン、アクションの定義。
- [scripts/open-google-gmail.sh](scripts/open-google-gmail.sh): Gmailパネルの開閉と監視デーモンの起動を担当するスクリプト。
- [scripts/panel.sh](scripts/panel.sh): `gogcli` から受信トレイを取得し、`fzf` で表示・操作するメインロジック。
- [scripts/daemon.sh](scripts/daemon.sh): 新着メールを定期確認し、Herdr経由で通知するデーモン。
- [scripts/messages.sh](scripts/messages.sh): システムのロケールに応じて英語または日本語の通知文を選択するスクリプト。
- [scripts/html_to_text.py](scripts/html_to_text.py): HTML形式のメールを読みやすいプレーンテキストへ変換するスクリプト。

## テスト

```bash
python3 -m unittest discover -s tests -v
```
