# 0052: mole 週次チェック通知を terminal-notifier へ移行

- Date: 2026-12-12
- Status: Accepted
- Supersedes: 0041

## 背景

ADR 0041 では、[terminal-notifier](https://github.com/julienXX/terminal-notifier) が 2017 年の v2.0.0 で停止し action button を持たないため、個人 tap（`vjeantet/tap`）の `alerter` を例外採用した。2026 年 8 月に `terminal-notifier` v3.0 / v3.1.0 がリリースされ、`UserNotifications` フレームワークへの移行とともに `-action` と `-timeout` が実装された。`homebrew-core` でも stable 3.1.0 が配信されている。

## 決定

`~/.config/mole/weekly-check.sh` の通知 backend を `homebrew-core` の `terminal-notifier`（v3.1.0+）へ移行し、`scripts/macos/setup.sh` から個人 tap `vjeantet/tap` と `alerter` を外す。

## 検討した代替案

- `vjeantet/tap/alerter` を継続する: 個人 tap を信頼境界に含め続けるリスクが残り、不採用とした。
- `swiftDialog`（`homebrew-cask`）を使う: `--notification` モードは非同期で 2 ボタン分岐ができず、ミニダイアログ UI に変わるうえ pkg インストールを要するため不採用とした。
- macOS 標準の `osascript` を使う: 外部依存はゼロになるが、通知バナーではなくモーダルダイアログで作業へ割り込む（`display notification` ではボタンを出せない）ため不採用とした。

## 影響

- 個人 tap `vjeantet/tap` を信頼境界から除外でき、パッケージ配布元を `homebrew-core` に戻せる。
- `terminal-notifier` は app bundle（`fr.julienxx.oss.terminal-notifier`）を持つため、システム設定の「通知」で独立して管理できる。初回セットアップ時は同アプリの通知許可が必要になる（未許可時は `exit=3` を返す）。
- `terminal-notifier` の対話出力契約（選択ボタンのラベルを stdout に出力、`-timeout` 満了時は `@TIMEOUT` を出力して `exit=6`）に script が依存する。
- ADR 0041 のうち、`mo clean` を `</dev/null` で non-interactive 実行する前提はそのまま継承する。
