<p align="center">
  <img src="docs/icon.png" width="120" alt="Ima icon">
</p>

<h1 align="center">Ima（今）</h1>

<p align="center">
  <b>Your schedule, scrolling through your menu bar.</b><br>
  今日の予定が、メニューバーを流れていく。
</p>

<p align="center">
  <a href="https://github.com/nnnnnnnnnke/Ima/releases"><img src="https://img.shields.io/github/v/release/nnnnnnnnnke/Ima?color=c79a5b" alt="Release"></a>
  <img src="https://img.shields.io/badge/macOS-13%2B-1b2030" alt="macOS 13+">
  <img src="https://img.shields.io/badge/arch-Apple%20Silicon%20%7C%20Intel-1b2030" alt="Universal">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/nnnnnnnnnke/Ima?color=c79a5b" alt="MIT"></a>
</p>

<p align="center">
  <img src="docs/ticker.gif" width="640" alt="Today's events scrolling through the macOS menu bar">
</p>

---

*English first, [日本語版はこちら](#ima日本語).*

**Ima**（今）is Japanese for "now". It keeps *today* in the corner of your eye, so you stop missing what's next.

## ⏱ The ticker

The headline feature: **today's remaining events flow through your menu bar** as a compact ticker — `[16:30]Standup [17:00]1on1 [17:30]Review` — always visible, zero clicks. When everything fits, it sits still; when it doesn't, it scrolls.

- **Today only.** Once your day is done it says so — it never confuses you with tomorrow's schedule
- **Notch-aware.** If macOS hides the ticker behind the MacBook notch, Ima detects it and narrows itself until it's visible again — then grows back when space frees up
- **The filling circle.** The little icon beside the ticker fills with gold as the day passes: empty at midnight, half at noon, full when the day is over. The app icon shares the same design
- **Hover** for the full list of what's left today

## 🗓 More than a ticker

<img src="docs/screenshot.png" align="right" width="280" alt="24-hour timeline window">

- **24-hour timeline** — a floating window with today's events laid out vertically, a live "now" line cutting through it, and overlapping events side by side
- **Notifications** — N minutes before each event (default 10) and at start time
- **Slack / Discord** — optional webhooks: a morning digest plus pre-event alerts to your channel
- **Calendar picker** — choose which calendars are shown and notified
- **No sign-in of its own** — reads whatever macOS Calendar already syncs (Google, iCloud, Exchange, …) via EventKit. No Electron, no dependencies

<br clear="right">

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

## Setup

1. Add your calendar account in **System Settings → Internet Accounts** — for Google, enable **Calendars**. No in-app OAuth
2. Launch Ima, grant **calendar access** and **notifications**

> **Shared Google calendars missing?** Google doesn't sync shared/group calendars to macOS by default. Open [calendar.google.com/calendar/syncselect](https://calendar.google.com/calendar/syncselect), check the calendars you want on your Mac, and save — they'll appear in Ima within a few minutes.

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

Click the menu bar item → **Show today's schedule** opens the timeline; the gear icon opens settings: notification lead time, always-on-top, calendars to show, Slack / Discord webhook URLs and the morning digest time.

## Notes

- New events you just created reach the Mac on its CalDAV schedule; **"Refresh now"** in the menu forces a remote fetch
- Regenerate the app icon with `swift make-icon.swift out.png [dayFraction]`

## License

[MIT](LICENSE)

---

<p align="center">
  <img src="docs/ticker.gif" width="640" alt="メニューバーを流れる今日の予定">
</p>

# Ima（日本語）

**Ima** は日本語の「今」。*今日* を常に視界の隅に置いて、「次の予定」を忘れない状態をつくるmacOSメニューバーアプリです。

## ⏱ ティッカー — 最大の特徴

**今日の残り予定がメニューバーを流れます。** `[16:30]スタンドアップ [17:00]1on1 [17:30]レビュー` のようなコンパクトなティッカーが常時表示され、クリックは不要。全部収まるときは静止し、収まらないときだけ流れます。

- **今日だけ。** 予定が終われば「予定なし」— 明日の予定と紛らわしくなることはありません
- **ノッチ対応。** MacBookのノッチにティッカーが隠されるとImaが自動検知し、表示されるまで幅を自動で縮めます（空きができれば広がって戻る自己修復型）
- **満ちる円。** ティッカーの隣の小さな円は1日の経過とともに金色に満ちていきます — 0時に空、正午に半分、1日の終わりに満ちる。アプリアイコンも同じデザインです
- **マウスオーバー**で今日の残り予定の全リストを表示

## 🗓 ティッカーだけじゃない

- **24時間タイムライン** — その日の予定を縦に並べたフローティングウィンドウ。現在時刻の赤いラインがリアルタイムに動き、重なった予定は横に並びます
- **通知** — 各予定のN分前（デフォルト10分）と開始時刻
- **Slack / Discord連携** — Webhookで毎朝のまとめ＋開始前アラートをチャンネルへ（任意）
- **カレンダー選択** — 表示・通知対象のカレンダーを選択可能
- **アプリ独自のサインインなし** — macOSカレンダーが同期しているもの（Google、iCloud、Exchange…）をEventKit経由でそのまま読みます。Electron不使用・外部依存ゼロ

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

## セットアップ

1. 「**システム設定 → インターネットアカウント**」にカレンダーのアカウントを追加 — Googleの場合は「**カレンダー**」をオン。アプリ内OAuthはありません
2. Imaを起動して**カレンダーへのアクセス**と**通知**を許可

> **共有カレンダーが出てこない場合**: Googleは共有・グループカレンダーをデフォルトではMacに同期しません。[calendar.google.com/calendar/syncselect](https://calendar.google.com/calendar/syncselect) を開いて同期したいカレンダーにチェックを入れて保存すると、数分でImaにも表示されます。

ログイン時の自動起動は、英語版セクションのplistを `~/Library/LaunchAgents/com.nukui.ima.plist` に保存して `launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.nukui.ima.plist` を実行してください。

## 設定

メニューバーの項目をクリック → 「**今日の予定を表示**」でタイムライン表示、歯車アイコンで設定画面：通知タイミング、常に手前に表示、表示カレンダー、Slack / Discord Webhook URLと毎朝のまとめ送信時刻。

## 補足

- 作成した直後の予定はmacOSの定期同期を待ちます。メニューの「**今すぐ更新**」でリモート取得を強制できます
- アプリアイコンは `swift make-icon.swift 出力先.png [経過割合]` で再生成できます

## ライセンス

[MIT](LICENSE)
