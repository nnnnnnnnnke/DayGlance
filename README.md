<p align="center">
  <img src="docs/icon.png" width="128" alt="Ima icon">
</p>

<h1 align="center">Ima</h1>

<p align="center">
  A tiny macOS menu bar app that keeps today's schedule always in sight —<br>
  a 24-hour timeline, notifications before each event, and optional Slack / Discord reminders.
</p>

---

*English first, [日本語版はこちら](#ima日本語).*

**Ima**（今）is Japanese for "now" — named after the glowing now-line at the heart of its icon and timeline.

Built with SwiftUI + EventKit. No account sign-in of its own, no Electron, no third-party dependencies — it reads whatever calendars macOS already knows about (Google, iCloud, Exchange, …).

<p align="center">
  <img src="docs/screenshot.png" width="330" alt="Ima timeline window">
</p>

## Features

- **Menu bar "next up"** — the next event and how soon it starts, always visible. The text is kept ultra-compact on purpose so the MacBook notch never swallows it
- **24-hour timeline** — a floating window showing today's events on a vertical timeline with a live "now" line; overlapping events are laid out side by side
- **Notifications** — macOS notifications N minutes before each event (default: 10) and at start time
- **Slack / Discord** — optional webhooks: a morning digest of the day's events plus pre-event alerts, sent to your channel
- **Calendar picker** — choose which calendars are shown (and notified about)

## Requirements

- macOS 13 or later
- Xcode or Command Line Tools (to build)
- Your calendars added to macOS: **System Settings → Internet Accounts**. For Google Calendar, add your Google account there and enable **Calendars** — no in-app OAuth needed

## Install

### Homebrew (recommended)

```bash
brew install nnnnnnnnnke/tap/ima
xattr -d com.apple.quarantine /Applications/Ima.app   # clear Gatekeeper quarantine (the app is not notarized)
open /Applications/Ima.app
```

### Manual download

Download `Ima-x.y.z.zip` from [Releases](https://github.com/nnnnnnnnnke/Ima/releases), unzip, and move `Ima.app` to Applications. Gatekeeper blocks the first launch of non-notarized apps — either run the `xattr -d` command above, or launch it once and approve it in **System Settings → Privacy & Security → "Open Anyway"**.

### Build from source

```bash
git clone https://github.com/nnnnnnnnnke/Ima.git
cd Ima
./build.sh                          # builds and installs ~/Applications/Ima.app
open ~/Applications/Ima.app
```

On first launch, allow **calendar access** and **notifications** when prompted.

### Start at login (optional)

Save this as `~/Library/LaunchAgents/com.nukui.ima.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>com.nukui.ima</string>
	<key>ProgramArguments</key>
	<array>
		<string>/usr/bin/open</string>
		<string>-a</string>
		<string>~/Applications/Ima.app</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
</dict>
</plist>
```

Then run `launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.nukui.ima.plist`.

## Settings

Click the menu bar item → **Show today's schedule** opens the window; the gear icon opens settings:

- Notification lead time / notify at start
- Keep window always on top
- Calendars to show
- Slack Incoming Webhook URL / Discord Webhook URL, and the morning digest time

## Notes

- On notched MacBooks, macOS hides menu bar items that would overlap the notch — that's why the status text is aggressively truncated.
- Regenerate the app icon after editing [make-icon.swift](make-icon.swift): `swift make-icon.swift` then rebuild.

## License

[MIT](LICENSE)

---

<p align="center">
  <img src="docs/icon.png" width="96" alt="Imaアイコン">
</p>

# Ima（日本語）

その日の予定を常に視界に入れておくための、小さなmacOSメニューバーアプリです。名前の「Ima」は日本語の「今」— アイコンとタイムラインの中心にある、光る現在時刻ラインに由来します。24時間タイムライン表示・開始前通知・Slack / Discord連携（任意）を備えています。

SwiftUI + EventKit製。アプリ独自のサインインは不要・Electron不使用・外部依存ゼロ。macOSに登録済みのカレンダー（Google、iCloud、Exchangeなど）をそのまま読み取ります。

## 機能

- **メニューバーに「次の予定」** — 次の予定と開始までの時間を常時表示。MacBookのノッチに隠されないよう、表示幅を意図的に最小化しています
- **24時間タイムライン** — その日の予定を縦のタイムラインに表示するフローティングウィンドウ。現在時刻の赤いラインがリアルタイムに動き、重なった予定は横に並べて描画します
- **通知** — 各予定のN分前（デフォルト10分）と開始時刻にmacOS通知
- **Slack / Discord連携** — Webhookを設定すると、毎朝の予定まとめと開始前アラートがチャンネルに届きます（任意）
- **カレンダー選択** — 表示（＝通知対象）にするカレンダーを選べます

## 動作環境

- macOS 13以降
- ビルドにXcodeまたはCommand Line Toolsが必要
- カレンダーをmacOSに登録しておくこと: **システム設定 → インターネットアカウント**。Googleカレンダーの場合はここでGoogleアカウントを追加し「**カレンダー**」をオンにするだけです（アプリ内OAuthはありません）

## インストール

### Homebrew（推奨）

```bash
brew install nnnnnnnnnke/tap/ima
xattr -d com.apple.quarantine /Applications/Ima.app   # 検疫解除（公証なしアプリのため）
open /Applications/Ima.app
```

### 手動ダウンロード

[Releases](https://github.com/nnnnnnnnnke/Ima/releases) から `Ima-x.y.z.zip` をダウンロードして解凍し、`Ima.app` をアプリケーションフォルダへ。公証していないアプリのため初回起動はGatekeeperにブロックされます — 上記の `xattr -d` コマンドを実行するか、一度起動を試みてから「**システム設定 → プライバシーとセキュリティ → このまま開く**」で許可してください。

### ソースからビルド

```bash
git clone https://github.com/nnnnnnnnnke/Ima.git
cd Ima
./build.sh                          # ビルドして ~/Applications/Ima.app に配置
open ~/Applications/Ima.app
```

初回起動時に**カレンダーへのアクセス**と**通知**を許可してください。

### ログイン時に自動起動（任意）

上記英語版のplistを `~/Library/LaunchAgents/com.nukui.ima.plist` に保存し、`launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.nukui.ima.plist` を実行します。

## 設定

メニューバーの項目をクリック → 「**今日の予定を表示**」でウィンドウ表示、歯車アイコンで設定画面が開きます:

- 通知のタイミング（開始N分前／開始時）
- ウィンドウを常に手前に表示
- 表示するカレンダー
- Slack Incoming Webhook URL / Discord Webhook URL、毎朝のまとめ送信時刻

## 補足

- ノッチ付きMacBookでは、ノッチと重なるメニューバー項目をmacOSが丸ごと非表示にします。ステータス表示を強めに切り詰めているのはそのためです。
- アプリアイコンは [make-icon.swift](make-icon.swift) を編集後、`swift make-icon.swift` で再生成できます。

## ライセンス

[MIT](LICENSE)
