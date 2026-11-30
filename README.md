# README

## macOS のタイトルバー

macOS では、システムの外観設定にかかわらず上部バーとターミナルの背景を黒にします。
標準タイトルバーの代わりに、macOS のウィンドウボタンをタブバーへ統合します。
`window_frame` でアクティブ時・非アクティブ時の背景を黒に指定しています。
WezTerm 20240203 で未対応の `MACOS_USE_BACKGROUND_COLOR_AS_TITLEBAR_COLOR` は使用していません。

## wezterm.local.lua

`~/.wezterm.local.lua` に置くと読み込まれる。

```lua
local wezterm = require 'wezterm'

return {
  font_size = 14,
  font = wezterm.font_with_fallback({
    'UD Digi Kyokasho N-R',
    "Cascadia Code PL",
    "Meiryo",
    "MS Gothic",
    "Segoe UI Emoji",
    "Segoe UI Symbol",
  }),
}
```
