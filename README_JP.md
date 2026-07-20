# herdr-google-gmail

`herdr-google-gmail` は、ターミナルワークスペースツールである [herdr](https://herdr.dev/) 用の Gmail 連携プラグインです。`fzf` と [gogcli](https://github.com/ogulcancelik/gogcli)（Google Workspace CLI）を駆使した TUI パネルを提供し、受信トレイの閲覧やメール操作（既読化、ブラウザ起動、ゴミ箱への移動など）を行えます。また、バックグラウンドでのメール監視と新着通知デーモンも搭載しています。

## 主な機能

- **受信トレイ閲覧 (TUI)**: `fzf` のインターフェース上で受信トレイ（直近30件）をブラウズ。`●`マークで未読メールを明示。
- **自動既読化**: メールをリストから選択（Enterキー）した瞬間に自動で既読にします。詳細から戻ると一覧表示にも即座に反映されます。
- **手動リロード**: `Ctrl-R` で受信トレイのメールを再読込。
- **メール詳細プレビュー**: `fzf` のプレビューウィンドウにメールの送信者、宛先、件名、および適切に改行や余白がフォーマットされた本文テキストを表示。
- **メールアクション**:
  - **Open in Browser** (ブラウザで開く): メールをWebブラウザで直接開きます。
  - **Trash** (ゴミ箱に移動): メールをゴミ箱（Trash）へ送る。
- **バックグラウンド監視 ＆ 新着通知**:
  - バックグラウンドで15分（デフォルト）周期でメールチェックを行い、新しい未読メールが届いた場合は `herdr` のポップアップ通知で知らせます。
  - パネルを開いたタイミングで監視デーモンが起動していなければ、自動的に裏で起動します。

## 動作要件

本プラグインを動作させるには、以下のツールが事前にシステムにインストールされ、`PATH` が通っている必要があります。

1. **[herdr](https://herdr.dev/)** (v0.7.0 以上)
2. **[fzf](https://github.com/junegunn/fzf)**
3. **[jq](https://jqlang.github.io/jq/)**
4. **[gogcli (gog)](https://github.com/ogulcancelik/gogcli)**
   - インストール後、Google アカウントとの認証設定（`gog login` 等）を完了させ、`gog gmail search` コマンドが単体で動作する状態にしてください。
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
type = "shell"
command = "herdr plugin action invoke open-google-gmail --plugin herdr-google-gmail"
description = "Open Gmail Panel"
```

上記の設定を行うことで、設定したキー（例: `prefix` のあとに `Shift+M`）を押すだけで Gmail パネルが現在のタブの右側にスプリットペインとして起動・トグル（すでに開いていればズーム/フォーカス、あるいはクローズ）します。

## カスタマイズ

バックグラウンド監視のチェック間隔（秒数）を変更したい場合は、環境変数 `HERDR_GMAIL_CHECK_INTERVAL` を設定してください。デフォルトは `900`（15分）です。

例 (5分に変更):
```bash
export HERDR_GMAIL_CHECK_INTERVAL=300
```

## プラグインの構成

- [herdr-plugin.toml](file:///home/masato/Workspace/herdr-google-gmail/herdr-plugin.toml): プラグインのメタデータ、ペイン、アクションの定義。
- [scripts/open-google-gmail.sh](file:///home/masato/Workspace/herdr-google-gmail/scripts/open-google-gmail.sh): Gmailパネルのトグル制御（開く、ズーム、閉じる）および監視デーモンの起動を担当するスクリプト。
- [scripts/panel.sh](file:///home/masato/Workspace/herdr-google-gmail/scripts/panel.sh): `gogcli` から受信トレイを取得し、`fzf` による TUI 受信トレイを表示・操作するためのメインロジック。
- [scripts/daemon.sh](file:///home/masato/Workspace/herdr-google-gmail/scripts/daemon.sh): バックグラウンドで周期的に新着チェックを行い、`herdr` 経由で通知を送るデーモンスクリプト。
- [scripts/html_to_text.py](file:///home/masato/Workspace/herdr-google-gmail/scripts/html_to_text.py): HTML形式のメールからタグを除去し、改行や余白を維持した読みやすいプレーンテキストへフォーマットするPythonスクリプト。
