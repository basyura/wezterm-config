local wezterm = require 'wezterm'
local config = wezterm.config_builder()
local act = wezterm.action
local isWindows = wezterm.target_triple:find("windows") ~= nil
local is_macos = wezterm.target_triple:find('darwin') ~= nil

-- 設定をマージするユーティリティ関数
-- テーブル同士の場合は「既に存在するキーのみ」を再帰的に上書きする。
-- 例: colors = { cursor_bg = 'orange' } が来た場合、config.colors の
-- 既存キー cursor_bg だけ変更し、他のサブキーは保持する。
local function merge_config(source)
  local function merge_existing(dst, src)
    for k, v in pairs(src) do
      local has = dst[k] ~= nil
      if has then
        if type(v) == 'table' and type(dst[k]) == 'table' then
          merge_existing(dst[k], v)
        else
          dst[k] = v
        end
      end
      -- dst に存在しないキーは無視（新規追加しない）
    end
  end

  for k, v in pairs(source) do
    if type(v) == 'table' and type(config[k]) == 'table' then
      merge_existing(config[k], v)
    else
      -- テーブル以外、または既存がテーブルでない場合はそのまま上書き
      config[k] = v
    end
  end
end

-- vim / nvim（tmux 経由も想定）を判定
local function is_vim_like(pane)
  local p = pane:get_foreground_process_name() or ''
  local base = (p:match('([^/\\]+)$') or p):lower() -- フルパス → basename → 小文字化
  return base == 'vim' or base == 'nvim'
end

-- ファイル存在チェック
local function file_exists(path)
  local f = io.open(path, 'r')
  if f ~= nil then f:close() return true end
  return false
end

-- Windows 用: 最初に見つかった zsh を返す
local function first_existing_path(paths)
  for _, p in ipairs(paths) do
    if file_exists(p) then
      return p
    end
  end
  return nil
end

local function windows_default_prog()
  local candidates = {
    'C:/svn/git-sdk/usr/bin/zsh.exe',
    'C:/git-sdk-64/usr/bin/zsh.exe',
    'C:/dev/gitsdk/usr/bin/zsh.exe',
    'C:/dev/git-sdk/usr/bin/zsh.exe',
  }
  -- どれも無ければ最後の候補（従来の既定と同等）
  local zsh = first_existing_path(candidates) or candidates[#candidates]
  return { zsh, '-l' }
end

if isWindows then
  config.default_prog = windows_default_prog()
  config.set_environment_variables = {
    MSYSTEM = 'UCRT64',
    CHERE_INVOKING = '1',
  }
  -- Windows: PowerShell 起動用のランチメニュー
  local launch_menu = {}
  -- PowerShell 7 (pwsh) があれば追加
  local pwsh = 'C:/Program Files/PowerShell/7/pwsh.exe'
  if file_exists(pwsh) then
    table.insert(launch_menu, {
      label = 'PowerShell 7',
      args = { pwsh, '-NoLogo' },
    })
  end
  -- Windows PowerShell (5.x)
  local powershell = 'C:/Windows/System32/WindowsPowerShell/v1.0/powershell.exe'
  if file_exists(powershell) then
    table.insert(launch_menu, {
      label = 'Windows PowerShell',
      args = { powershell, '-NoLogo' },
    })
  end
  if #launch_menu > 0 then
    merge_config({ launch_menu = launch_menu })
  end
end

-- ime
merge_config({
  use_ime = true,
  macos_forward_to_ime_modifier_mask = 'SHIFT|CTRL',
})

if isWindows then
  merge_config({
    font_size = 11,
    line_height = 1.2,
    font = wezterm.font_with_fallback({
      { family = 'UD Digi Kyokasho N-R', weight = 'Bold'},
      "Cascadia Code PL",
      "HackGen",
      "MS Gothic",
      "Segoe UI Emoji",
      "Segoe UI Symbol",
    }),
    -- window_decorations = "INTEGRATED_BUTTONS",
  })
else
  -- mac
  merge_config({
    font_size = 13,
    line_height = 1.2,
    font = wezterm.font_with_fallback({
      'Monaco',
      'HackGen',
    })
  })
end

if is_macos then
  config.window_decorations = 'INTEGRATED_BUTTONS|RESIZE'
  config.integrated_title_button_style = 'MacOsNative'
  config.use_fancy_tab_bar = true
  config.window_frame = {
    active_titlebar_bg = '#000000',
    inactive_titlebar_bg = '#000000',
  }
end

-- term
merge_config({
  audible_bell = "Disabled",
  warn_about_missing_glyphs = false, -- font が無い場合の警告
  skip_close_confirmation_for_processes_named = {
    "zsh",
    "zsh.exe",
    "cmd.exe",
    "powershell.exe",
  },
})

-- color
merge_config({
  color_scheme = "Dracula+",
  inactive_pane_hsb = {
    brightness = 1.0,
    saturation = 1.0,
  },
  colors = {
    background = is_macos and '#000000' or nil,
    foreground = '#e0e0e0',
    cursor_border = 'black', -- カーソル枠線色（ブロックカーソル用）
    cursor_fg = 'black', -- カーソル上の文字色（反転色）
    cursor_bg = 'orange', -- カーソル本体の色
    split = 'darkgray', -- ペイン枠線の色
    tab_bar = {
      active_tab = {
        bg_color = '#696969',
        fg_color = '#ffffff',
      },
      inactive_tab = {
        bg_color = '#000000',
        fg_color = '#ffffff',
      },
      new_tab = {
        bg_color = '#000000',
        fg_color = '#ffffff',
      },
    }
  },
})

-- コマンドパレット
merge_config({
  command_palette_font_size = 17.0,
  command_palette_rows = 15,
})

-- タブ
merge_config({
  tab_max_width = 50,
})

-- ウインドウタイトル
wezterm.on("format-window-title", function(tab, pane, tabs, panes, cfg)
  return "wezterm"
end)

wezterm.on('format-tab-title', function(tab)
  local title = tab.active_pane.title
  local min_width = 30
  -- タイトルをスペースで埋めて右側を切り詰める
  local padded = title .. string.rep(' ', min_width)
  return ' ' .. wezterm.truncate_right(padded, min_width) .. ' '
end)

-- Ctrl+V のスマート動作
wezterm.on('smart-paste', function(win, pane)
  if is_vim_like(pane) then
    -- vim 中は WezTerm 側では貼り付けず、^V をそのまま送る
    win:perform_action(act.SendKey { key = 'v', mods = 'CTRL' }, pane)
  else
    -- vim 以外ではクリップボードから貼り付け
    win:perform_action(act.PasteFrom 'Clipboard', pane)
  end
end)

-- keys
merge_config({
  leader = { key = 'x', mods = 'CTRL', timeout_milliseconds = 1000 },
  keys = {
    -- 貼り付け
    { key = 'v', mods = 'CTRL', action = act.EmitEvent 'smart-paste' }, -- Ctrl+V
    { key = 'v', mods = 'SUPER', action = act.PasteFrom 'Clipboard' }, -- Cmd+V
    -- コマンドパレット
    { key = 'p', mods = 'LEADER|CTRL', action = act.ActivateCommandPalette },
    -- Ctrl+. → 次のタブへ
    { key = '.', mods = 'CTRL', action = wezterm.action.ActivateTabRelative(1) },
    -- Ctrl+, → 前のタブへ
    { key = ',', mods = 'CTRL', action = wezterm.action.ActivateTabRelative(-1) },
    -- Ctrl+Shift+> → タブを右へ移動
    { key = '>', mods = 'CTRL|SHIFT', action = act.MoveTabRelative(1) },
    -- Ctrl+Shift+< → タブを左へ移動
    { key = '<', mods = 'CTRL|SHIFT', action = act.MoveTabRelative(-1) },
    -- Ctrl+[ で 1 行上にスクロール
    { key = '[', mods = 'CTRL', action = wezterm.action.ScrollByLine(-5) },
    -- Ctrl+] で 1 行下にスクロール
    { key = ']', mods = 'CTRL', action = wezterm.action.ScrollByLine(5) },

    -- Ctrl+X, Ctrl+V で右に分割（縦割り）
    { key = 'v', mods = 'LEADER|CTRL', action = act.ActivateCopyMode },
    -- ペイン移動
    { key = '@', mods = 'CTRL', action = act.ActivatePaneDirection 'Next' },
    { key = 'h', mods = 'LEADER|CTRL', action = act.ActivatePaneDirection 'Left' },
    { key = 'j', mods = 'LEADER|CTRL', action = act.ActivatePaneDirection 'Down' },
    { key = 'k', mods = 'LEADER|CTRL', action = act.ActivatePaneDirection 'Up' },
    { key = 'l', mods = 'LEADER|CTRL', action = act.ActivatePaneDirection 'Right' },
    -- Ctrl-X, Ctrl-B → ^X^B を送信
    { key = 'b', mods = 'LEADER|CTRL', action = act.SendString('\x18\x02') },
    -- Ctrl-X, Ctrl-A → ^X^A を送信
    { key = 'a', mods = 'LEADER|CTRL', action = act.SendString('\x18\x01') },
    -- Ctrl-X, Ctrl-S → ^X^S を送信
    { key = 's', mods = 'LEADER|CTRL', action = act.SendString('\x18\x13') },
    -- Ctrl-X, Ctrl-N で 新規タブを開く
    { key = 'n', mods = 'LEADER|CTRL', action = act.SpawnTab 'CurrentPaneDomain' },
    -- Ctrl-X, Ctrl-Space → ランチャー（Launch Menu から PowerShell を選択可）
    { key = 'Space', mods = 'LEADER|CTRL', action = act.ShowLauncher },
    -- フルスクリーンを解除
    { key = "Enter", mods = "ALT", action = wezterm.action.DisableDefaultAssignment, },
  },
})

-- mouse
merge_config({
  mouse_bindings = {
    -- 左クリックで URL を開く。選択中の場合はクリップボードへコピー
    {
      event = { Up = { streak = 1, button = 'Left' } },
      mods = 'NONE',
      action = act.CompleteSelectionOrOpenLinkAtMouseCursor 'Clipboard',
    },
    -- ダブルクリック/トリプルクリックで選択後に自動コピー
    {
      event = { Up = { streak = 2, button = 'Left' } },
      mods = 'NONE',
      action = act.CompleteSelection 'Clipboard',
    },
    {
      event = { Up = { streak = 3, button = 'Left' } },
      mods = 'NONE',
      action = act.CompleteSelection 'Clipboard',
    },
    -- 右クリックで貼り付け
    {
      event = { Down = { streak = 1, button = 'Right' } },
      mods = 'NONE',
      action = act.PasteFrom 'Clipboard',
    },
    -- 明示的に URL を開きたい場合の補助操作
    {
      event = { Up = { streak = 1, button = 'Left' } },
      mods = 'CTRL',
      action = wezterm.action.OpenLinkAtMouseCursor,
    },
  },
})

-- ローカル上書き設定の読み込み（ホーム直下の .wezterm.local.lua を対象）
do
  local home = wezterm.home_dir or os.getenv('HOME') or os.getenv('USERPROFILE') or '.'
  home = home:gsub('\\', '/')
  local local_path = home .. '/.wezterm.local.lua'

  local f = io.open(local_path, 'r')
  if f ~= nil then
    f:close()
    local ok, ret = pcall(dofile, local_path)
    if ok then
      if type(ret) == 'table' then
        merge_config(ret)
      elseif type(ret) == 'function' then
        pcall(ret, config, wezterm, merge_config)
      end
    end
  end
end

return config
