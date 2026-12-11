local wezterm = require 'wezterm'
local config = wezterm.config_builder()

-- ===========================================================================
-- FONT -- Consolas, which is what Cursor's terminal has always used: VS Code
-- leaves terminal.integrated.fontFamily unset, so it inherits editor.fontFamily,
-- whose Windows default is "Consolas, 'Courier New', monospace".
--
-- VS Code sizes in pixels, WezTerm in points: 14px = 10.5pt at 96dpi.
-- Symbols Nerd Font Mono is bundled with WezTerm and catches the glyphs
-- Consolas lacks -- the spinners and icons Claude Code draws.
-- ===========================================================================
config.font = wezterm.font_with_fallback {
  'Consolas',
  'Symbols Nerd Font Mono',
}
-- LINUX 2026-10-30: 13.0, up one at Michael's word. Windows was 12.0.
config.font_size = 13.0

-- ===========================================================================
-- CURSOR
--
-- WezTerm eases the cursor in and out rather than blinking it outright, and
-- that fade compounds with an agent redrawing its spinner into visible
-- flicker. animation_fps = 1 with Constant easing is the documented cure:
-- instant on, instant off, no tweening. Kill blinking altogether with
-- cursor_blink_rate = 0.
-- ===========================================================================
config.animation_fps = 1
config.cursor_blink_ease_in = 'Constant'
config.cursor_blink_ease_out = 'Constant'
config.cursor_blink_rate = 0     -- no blinking at all; steady block

-- The cursor flash while Claude thinks is NOT blinking. Measured 2026-09-16:
-- the conpty.dll bundled with this build rewrites every Claude frame as
--   hide-cursor, sync-begin, sync-end, draw, show-cursor
-- and WezTerm puts everything before a sync-begin on screen at once, so
-- the hidden cursor is drawn; the rest, show-cursor included, then waits out
-- this coalescing delay (default 3ms). 0 = no wait, no visible gap.
-- Since 20220903 (changelog). Revert = delete this line.
config.mux_output_parser_coalesce_delay_ms = 0

-- ===========================================================================
-- COLORS -- two palettes, on purpose.
--
--   CONTENT (what programs print) = Michael's Cursor terminal, exactly.
--     Source: Cursor settings.json workbench.colorCustomizations for the four
--     he overrode, plus Cursor's own built-in defaults for the twelve he never
--     set (read out of workbench.desktop.main.js, 2026-09-14).
--
--   CHROME (tab bar, cursor, selection, split lines) = Claude Code's
--     "Chrome (Side7 Warm Theater)" theme, ~/.claude/themes/chrome.json.
--     The frame matches the agent UI living inside it.
--
-- No color_scheme line: every color below is stated outright, so nothing
-- arrives from a scheme we did not choose.
-- ===========================================================================
config.colors = {
  foreground = '#D4D4D4',  -- Cursor: terminal.foreground
  background = '#1E1E1E',  -- Cursor: editor background, dark theme

  --        MINE = set by hand in Cursor    VSC = Cursor's built-in default
  ansi = {
    '#000000',  -- 0 black        VSC
    '#cc4040',  -- 1 red          MINE
    '#80d467',  -- 2 green        MINE
    '#e5e510',  -- 3 yellow       VSC
    '#2472c8',  -- 4 blue         VSC
    '#bc3fbc',  -- 5 magenta      VSC
    '#7f95b8',  -- 6 cyan         MINE
    '#e5e5e5',  -- 7 white        VSC
  },
  brights = {
    '#666666',  -- 8  bright black    VSC
    '#f14c4c',  -- 9  bright red      VSC
    '#23d18b',  -- 10 bright green    VSC
    '#f5f543',  -- 11 bright yellow   VSC
    '#9EDBFF',  -- 12 bright blue     MINE
    '#d670d6',  -- 13 bright magenta  VSC
    '#29b8db',  -- 14 bright cyan     VSC
    '#e5e5e5',  -- 15 bright white    VSC
  },

  -- Cursor block: warm sand, from Claude's claudeShimmer.
  -- PROVEN 2026-09-16: no hollow cursor in the active pane on this build.
  -- cursor_border only colors the outline in INACTIVE panes; the active
  -- block is all cursor_bg, so cursor_bg = background makes it vanish.
  cursor_bg = '#bbbda4',
  cursor_fg = '#171817',
  cursor_border = '#bbbda4',

  -- Leader-key cue: the cursor turns olive while LEADER is armed.
  compose_cursor = '#a6a487',  -- Claude: permission

  selection_bg = '#3a3a32',  -- Claude: selectionBg
  selection_fg = '#e2ded6',  -- Claude: suggestion

  split = '#716e69',           -- Claude: bashBorder -- the line between panes
  scrollbar_thumb = '#3c3b38', -- Claude: rate_limit_empty

  -- Tab bar. Active tab is deliberately the lightest thing in the bar.
  tab_bar = {
    background = '#171817',                              -- Claude: inverseText
    -- Flipped: the active tab sits flush with the bar, unlit. The grey plate
    -- is what marks a tab as NOT the one you are in.
    active_tab   = { bg_color = '#171817', fg_color = '#e2ded6', intensity = 'Bold' },
    inactive_tab = { bg_color = '#2c2c2a', fg_color = '#85827d' },
    inactive_tab_hover = { bg_color = '#2c2c2a', fg_color = '#aaa69f', italic = false },
    new_tab       = { bg_color = '#20211f', fg_color = '#5d5b58' },
    new_tab_hover = { bg_color = '#353532', fg_color = '#e2ded6' },
    inactive_tab_edge = '#2c2c2a',                       -- seam between tabs
  },
}

-- ===========================================================================
-- DISPLAY BACKEND + FRAME on Linux (GNOME 46, build cab25161), 2026-10-30.
--
-- WezTerm on GNOME's Wayland has a known bug: issues 5332, 6025, 6296, and
-- PR 8145, unmerged. Read from the build's source:
-- window/src/os/wayland/window.rs.
--   * No TITLE in window_decorations: WezTerm draws no frame, and dragging
--     the tab bar is not implemented on Wayland. The window can't move.
--   * Exactly TITLE|RESIZE, the default: WezTerm asks GNOME to draw the
--     frame. GNOME never does, and WezTerm hides its own. Same result.
--   * Any other value WITH TITLE: WezTerm draws its own frame, a 24 px dark
--     strip (#3a3a3a, fixed colour) with minimize/maximize/close, plus 4 px
--     edges to resize by. Drag the strip to move. Tried with 'TITLE';
--     Michael didn't like the strip.
--
-- CHOSEN: X11 (enable_wayland = false) with window_decorations = 'NONE'.
-- The tab bar drags the window, but there are no buttons and no edge
-- resize. Under X11, any value with buttons gets GNOME's white title bar
-- (Motif hints). Resize with GNOME: Super + drag with the resize button.
--
-- enable_wayland is read at start only: close every WezTerm window and
-- reopen. CTRL+SHIFT+R does not switch it.
-- ===========================================================================
config.enable_wayland = false

-- ===========================================================================
-- WINDOW FRAME
--
-- RETRO tab bar + no title bar.
--
-- The retro bar is drawn as a row of the terminal's own grid, inside the
-- window. The FANCY bar is drawn in the titlebar region -- so on Windows,
-- removing the titlebar left it nowhere to draw and it vanished, taking the
-- integrated buttons with it (tried twice, 2026-09-14).
--
-- RESIZE = keep resizable edges, drop the Windows title bar. That bar is
-- painted white by Windows itself (Light app mode, AppsUseLightTheme = 0x1)
-- and no option on this stable build can recolor it -- so it goes.
--
-- With no title bar there are no window buttons. Use:
--   CTRL+SHIFT+M   minimize        ALT+ENTER      full screen
--   CTRL+SHIFT+drag anywhere       move the window
-- ===========================================================================
-- EXPERIMENT 2026-09-14: fancy bar + plain RESIZE. The two earlier failures
-- (tab bar invisible) both had INTEGRATED_BUTTONS as well, so the buttons were
-- never ruled out as the cause. The fancy bar draws tabs as rounded buttons
-- with vertical space around them -- breathing room the retro bar cannot give.
-- Revert = set this back to false.
config.use_fancy_tab_bar = true
-- LINUX 2026-10-30: 'NONE', under X11. See DISPLAY BACKEND above. The three
-- integrated_* lines below are inert without INTEGRATED_BUTTONS.
--   Minimize ALT+M or Super+H   Maximize Super+Up   Half screen Super+Left/Right
-- Windows value was 'INTEGRATED_BUTTONS|RESIZE'.
config.window_decorations = 'NONE'
config.integrated_title_button_style = 'Windows'
config.integrated_title_buttons = { 'Hide', 'Maximize', 'Close' }
-- Resting color of those three glyphs. Default 'Auto' computes its own (white
-- on a dark bar) and ignores window_frame.button_fg, which only covers hover.
config.integrated_title_button_color = '#85827d'
config.tab_max_width = 28          -- retro bar only; no effect while fancy

-- Belt and braces: the tab bar is always on, even at a single tab.
config.enable_tab_bar = true
config.hide_tab_bar_if_only_one_tab = false

-- window_frame styles the FANCY bar: its height follows font_size.
config.window_frame = {
  -- Consolas to match the terminal (WezTerm's default here is proportional
  -- Roboto). Symbols Nerd Font Mono behind it carries the agent icons.
  font = wezterm.font_with_fallback { 'Consolas', 'Symbols Nerd Font Mono' },
  font_size = 12.0,                    -- Linux 2026-10-30; Windows was 11
  active_titlebar_bg = '#171817',      -- the bar itself, focused
  inactive_titlebar_bg = '#171817',    -- and unfocused -- same, no flicker

  -- Integrated minimize / maximize / close. Smoked grey at rest, lighting up
  -- under the pointer so they are findable without shouting.
  button_fg = '#85827d',               -- Claude: inactive
  button_bg = '#171817',               -- same as the bar: no button plates
  button_hover_fg = '#e2ded6',         -- Claude: suggestion
  button_hover_bg = '#353532',         -- Claude: userMessageBackgroundHover

  -- PROVEN 2026-09-14: this is what buys breathing room ABOVE the tabs on
  -- Windows, despite the docs calling borders "primarily for Wayland client-
  -- side decorations". Colored to match the bar so it reads as one surface.
  border_top_height = '6px',
  border_top_color = '#171817',
}

-- Padding. PROVEN 2026-09-14: top padding lands BETWEEN the tab bar and the
-- terminal content -- it does not push the retro tab bar down. The retro bar
-- is welded to the window's top edge. Left at the defaults; do not retry this
-- lever for breathing room above the tabs.
config.window_padding = {
  left = '1cell',
  right = '1cell',
  top = '0.5cell',
  bottom = '0.5cell',
}

-- Window size at launch, in character cells. 107 x 42 at font_size 12 is a
-- 986 x 857 px window -- measured off Michael's screenshot 2026-09-16 (cells
-- are 9 x 19 px). Every NEW window opens at this size, ALT+N included; open
-- windows are left alone. Change font_size and the pixel size follows.
-- No position: Windows decides where it lands.
config.initial_cols = 107
config.initial_rows = 42

-- ===========================================================================
-- AGENT ROSTER
--
-- Truth is ~/repos/*/.claude/agents/*.md, plus the same folder in each of
-- HOME_REPOS -- every agent that exists appears in the ALT+A picker, listed
-- below or not. How its tab looks comes from
-- AGENT_LOOKS: one line per agent, all of them in this one place. An agent
-- with no line gets a plain dot, in a color picked from its own name.
--
-- LOADING THIS FILE READS NOTHING BUT THIS FILE. WezTerm holds its config
-- lock for the whole of a load -- the lock every window takes to draw
-- (config/src/lib.rs, nightly cab25161). So the roster is read when a picker
-- opens -- ALT+A, ALT+SHIFT+A, ALT+R -- by wezterm.glob, on a worker thread.
-- On Windows that kept a stalled WSL bridge from freezing the window; on
-- Linux the files are local, and the rule costs nothing. Read once per load;
-- after adding an agent, CTRL+SHIFT+R and the next picker sees it.
--
-- LINUX 2026-10-30: plain /home/bm paths. On Windows these were
-- \\wsl.localhost\Ubuntu-24.04\home\bm\ with backslashes.
-- ===========================================================================
local HOME_DIR = wezterm.home_dir .. '/'
local REPOS_DIR = HOME_DIR .. 'repos/'
local AGENTS_GLOB = REPOS_DIR .. '*/.claude/agents/*.md'

-- Repos that live in ~ itself, not ~/repos. Read the same way: every agent
-- in the repo's .claude/agents appears as "<repo>/<agent>" and starts in
-- ~/<repo>. One glob each. Gungnir is celox's, since 2026-10-18 -- before
-- that he was a user-level agent, "universal/celox", started in ~/repos.
-- corsair is Corsair's (Codex), since 2026-11-02. ritsuko moved out of
-- ~/repos/Nerv_HQ into ~/ritsuko on 2026-11-08. sumeragi is the first
-- Gemini seat (see GEMINI_SEATS), since 2026-11-12. serina is the first Muse
-- seat (see MUSE_SEATS), since 2026-11-16.
local HOME_REPOS = { 'Gungnir', 'corsair', 'ritsuko', 'serina', 'sumeragi' }

-- Codex seats: one resident per repo, defined by that repo's
-- .codex/config.toml. Plain `codex` started in the repo becomes them -- there
-- is no per-agent flag -- so the key names the resident and its repo. Listed
-- only while that config.toml exists, in ~/repos/<repo> or, for a repo in
-- HOME_REPOS, in ~/<repo>. ALT+R runs `codex resume`, whose picker shows
-- this repo's sessions.
local CODEX_SEATS = {
  'AAA_Wunder/sears',
  'Ark/aramaki',
  'Ghostline_02/0xWIRE',
  'Ghostline_03/aldus',         -- Director, 2026-11-23
  'HALO/foehammer',
  'Mint/wyon',                  -- Director / Foreman
  'Nerv_04/logicoma-1',
  'Nerv_05/puppetmaster',
  'Nerv_Branch01/tomcat',
  'Nerv_Branch02/coke',
  'Pribnow_Box/anaheim',
  'Project2502/caliper',
  'Project2503/neuromancer',
  'Project2505/metron',
  'Project2506/huygens',        -- Director, 2026-11-23
  'SEELE_02/anvil',
  'SEELE_03/klinker',
  'SEELE_04/flask',
  'SEELE_05/savage',            -- Sovereign
  'Tabgha/keel-lorenz',         -- Director
  'Vist_Foundation/minerva',
  'Gungnir/cypher',
  'corsair/corsair',
}

-- Codex seats with their own launcher, since 2026-11-23: the repo's
-- executable .codex/<name>, which picks its own folder and role and execs
-- `codex` with any further arguments passed on, so ALT+R runs
-- `.codex/<name> resume`. Project2506 and Ghostline_03's read
-- .codex/<name>.toml and start in the repo, beside a plain-`codex` resident.
-- Armament_Grid's start in a division folder, Tactical/ or Centcom/: the
-- Directors as plain `codex` there, the Foremen through .codex/foreman. The
-- tab is still told the repo root, so ALT+\\ splits from them land there,
-- not in the division. Started by absolute path, the way Michael tested
-- them. Found the same way as a Codex seat's repo; listed only while the
-- launcher exists.
local CODEX_LAUNCHERS = {
  'Armament_Grid/emile',        -- Centcom Foreman
  'Armament_Grid/noble-six',    -- Centcom Director / Foreman
  'Armament_Grid/priss',        -- Tactical Foreman
  'Armament_Grid/sylia',        -- Tactical Director / Foreman
  'Ghostline_03/caxton',        -- Foreman
  'Project2506/gnomon',         -- Foreman
  'Tabgha/el-baz',              -- Science and measurement Foreman
  'Tabgha/ion-47',              -- Contact microstructure and Interceptor science Foreman
  'Tabgha/northcutt',           -- Eva systems and campaigns Foreman
}

-- Gemini seats, on Google's Antigravity CLI (`agy`, ~/.local/bin), since
-- 2026-11-12. Each is a named agent: `agy --project <repo> --agent <name>`,
-- the project the repo's name in lowercase. agy does not pick a project from
-- the folder it starts in; without --project every seat shares one
-- default-cli-project and its permissions. The project is
-- ~/.gemini/config/projects/<repo>.json (sumeragi's ruling, 2026-11-12). Its file
-- .agents/agents/<name>.md (or <name>/agent.md) in its repo, found the same
-- way as a Codex seat's repo. Listed only while that file exists. Listed by
-- name, not globbed, so a repo's Gemini subagents stay off the list.
-- agy has no flag that opens its resume picker (that is /resume, inside), so
-- ALT+R runs `--continue`: the most recent conversation in that repo
-- (agy 1.5.7 --help and changelog).
-- Every agy launch carries AGY_CLI_DISABLE_ESCAPE_SEQUENCE_OPTIMIZATIONS=1,
-- agy's conservative drawing mode (on its own only in Google Cloud Shell). It
-- stops the cursor-shortcut escapes that garbled WezTerm in agy's full-screen
-- (altscreen) mode; with it, full-screen draws clean (Michael, 2026-11-12, on
-- 20260929-043349-cab25161). Undocumented: sumeragi found it in the agy 1.5.7
-- binary. Set through `env`, since systemd-run takes the first word after `--`
-- as the program and a bare VAR=1 there would not run.
local GEMINI_SEATS = {
  'sumeragi/sumeragi',
}

-- Muse seats, on Muse Code (`muse`, ~/.local/bin), since 2026-11-16. Like
-- Codex, a seat is its repo: muse takes no agent flag, and plain `muse`
-- started in the repo boots the resident from .muse/<name>.md (delivered by
-- the repo's .muse/hooks.json). Listed only while that file exists, in
-- ~/repos/<repo> or, for a repo in HOME_REPOS, in ~/<repo>. ALT+R runs
-- `muse resume`, which with no argument opens this workspace's session
-- picker (muse 1.4.20 resume --help).
local MUSE_SEATS = {
  'HALO/dawn',
  'serina/serina',
}

-- Claude seats booted from an Instruktion, not as an --agent, since
-- 2026-11-19 (Project2505 first). The seat's file is
-- .claude/instruktion/<name>.md, appended to Claude Code's own system prompt,
-- so the session still reads the repo's CLAUDE.md, subagents and skills.
-- Its memory is .claude/agent-memory/<name> via --settings
-- autoMemoryDirectory; the same --settings sets outputStyle "Proactive" (a
-- built-in, case-sensitive; any other spelling silently gives the default).
-- The --agent seats get the same style from add_claude, below.
-- Model and effort are per seat, so they are
-- listed here. Found the same way as a Codex seat's repo; listed only while the
-- Instruktion exists. If the repo also has .claude/agents/<name>.md, this
-- launch wins. ALT+R passes the same flags with --resume: the system prompt
-- snapshot replays as-is on resume, but is re-rendered after a compaction
-- and then needs the file again.
local CLAUDE_SEATS = {
  ['AAA_Wunder/hornet']     = { model = 'opus',  effort = 'xhigh' },  -- Foreman, 2026-11-29
  ['AAA_Wunder/wildcat']    = { model = 'opus',  effort = 'xhigh' },  -- Foreman, 2026-11-29
  ['Armament_Grid/hazop']   = { model = 'opus',  effort = 'max' },    -- Director, Centcom, 2026-11-23
  ['Armament_Grid/misato']  = { model = 'fable', effort = 'max' },    -- Director, Tactical, 2026-11-23
  ['Armament_Grid/penpen']  = { model = 'opus',  effort = 'max' },    -- Foreman, Tactical, 2026-11-23
  ['Armament_Grid/venator'] = { model = 'opus',  effort = 'max' },    -- Foreman, Centcom, 2026-11-23
  ['Ghostline_02/bluebox']  = { model = 'fable', effort = 'xhigh' },  -- Director, 2026-11-22
  ['Ghostline_02/vblank']   = { model = 'opus',  effort = 'xhigh' },  -- Foreman, 2026-11-22
  ['Ghostline_03/telecine'] = { model = 'fable', effort = 'xhigh' },  -- Director, 2026-11-23
  ['Ghostline_03/timecode'] = { model = 'opus',  effort = 'xhigh' },  -- Foreman, 2026-11-23
  ['HALO/orbital']          = { model = 'fable', effort = 'max' },    -- Director
  ['HALO/reaper']           = { model = 'opus',  effort = 'xhigh' },  -- Foreman
  ['Magi_1/balthasar-2']    = { model = 'opus',  effort = 'xhigh' },  -- Foreman, 2026-11-22
  ['Magi_1/casper-3']       = { model = 'opus',  effort = 'xhigh' },  -- Foreman, 2026-11-22
  ['Magi_1/melchior-1']     = { model = 'opus',  effort = 'xhigh' },  -- Foreman, 2026-11-22
  ['Mint/gresham']          = { model = 'fable', effort = 'xhigh' },  -- Director, 2026-12-08
  ['Mint/rennie']           = { model = 'opus',  effort = 'xhigh' },  -- Foreman, 2026-12-08
  ['Nerv_04/kusanagi']     = { model = 'opus',  effort = 'xhigh' },  -- Opus Faktor, 2026-11-19
  ['Nerv_05/lyapunov']      = { model = 'sonnet', effort = 'xhigh' }, -- Foreman, 2026-11-19
  ['Nerv_05/unicity']       = { model = 'fable', effort = 'xhigh' },  -- Director, 2026-12-09
  ['Nerv_Branch01/knox']    = { model = 'opus',  effort = 'max' },    -- Foreman, 2026-11-28
  ['Pribnow_Box/mirai']     = { model = 'opus',  effort = 'xhigh' },  -- Foreman
  ['Project2503/wintermute'] = { model = 'opus', effort = 'xhigh' }, -- Foreman, 2026-11-22
  ['Project2505/karatsuba'] = { model = 'opus',  effort = 'xhigh' },  -- Foreman
  ['Project2505/vernier']   = { model = 'fable', effort = 'xhigh' },  -- Director
  ['Project2506/ramsden']   = { model = 'opus',  effort = 'xhigh' },  -- Foreman, 2026-11-23
  ['Project2506/sextant']   = { model = 'fable', effort = 'xhigh' },  -- Director, 2026-11-23
  ['SEELE_05/definetti']    = { model = 'fable', effort = 'xhigh' },  -- Sovereign, 2026-12-08
  ['Viper/viper']           = { model = 'opus',  effort = 'xhigh' },  -- WezTerm, 2026-11-22
  ['ritsuko/ritsuko']       = { model = 'fable', effort = 'max' },
}

-- Colors by name -- the same hexes as the palette above.
local COLOR_NAMES = {
  red = '#cc4040', green = '#80d467', yellow = '#f5f543', blue = '#9EDBFF',
  magenta = '#d670d6', cyan = '#29b8db', white = '#e5e5e5',
}

-- ---------------------------------------------------------------------------
-- ICONS -- every name here draws exactly its own glyph, and nothing else can.
--
-- CODICONS is VS Code's icon set as it exists in the Symbols Nerd Font Mono
-- bundled with this build: U+EA60..U+EBEB, 388 glyphs, under VS Code's names
-- (hyphens are underscores here; AGENT_LOOKS takes either). Built 2026-09-29
-- from `wezterm ls-fonts --text` over the whole range -- the font's own
-- glyph names -- checked against Nerd Fonts' glyphnames.json. Codicons newer
-- than this font (map, target, vr, ...) are left out on purpose: they would
-- draw as an empty box. Browse the set by name:
-- https://microsoft.github.io/vscode-codicons/dist/codicon.html
-- ---------------------------------------------------------------------------
local CODICONS = {
  account='\u{eb99}', activate_breakpoints='\u{ea97}', add='\u{ea60}',
  archive='\u{ea98}', arrow_both='\u{ea99}', arrow_down='\u{ea9a}',
  arrow_left='\u{ea9b}', arrow_right='\u{ea9c}', arrow_small_down='\u{ea9d}',
  arrow_small_left='\u{ea9e}', arrow_small_right='\u{ea9f}',
  arrow_small_up='\u{eaa0}', arrow_swap='\u{ebcb}', arrow_up='\u{eaa1}',
  azure='\u{ebd8}', azure_devops='\u{ebe8}', beaker='\u{ea79}',
  beaker_stop='\u{ebe1}', bell='\u{eaa2}', bell_dot='\u{eb9a}',
  bold='\u{eaa3}', book='\u{eaa4}', bookmark='\u{eaa5}',
  bracket_dot='\u{ebe5}', bracket_error='\u{ebe6}', briefcase='\u{eaac}',
  broadcast='\u{eaad}', browser='\u{eaae}', bug='\u{eaaf}',
  calendar='\u{eab0}', call_incoming='\u{eb92}', call_outgoing='\u{eb93}',
  case_sensitive='\u{eab1}', check='\u{eab2}', check_all='\u{ebb1}',
  checklist='\u{eab3}', chevron_down='\u{eab4}', chevron_left='\u{eab5}',
  chevron_right='\u{eab6}', chevron_up='\u{eab7}', chrome_close='\u{eab8}',
  chrome_maximize='\u{eab9}', chrome_minimize='\u{eaba}',
  chrome_restore='\u{eabb}', circle='\u{eabc}', circle_filled='\u{ea71}',
  circle_large='\u{ebb5}', circle_large_filled='\u{ebb4}',
  circle_large_outline='\u{ebb5}', circle_outline='\u{eabc}',
  circle_slash='\u{eabd}', circle_small_filled='\u{eb8a}',
  circuit_board='\u{eabe}', clear_all='\u{eabf}', clippy='\u{eac0}',
  close='\u{ea76}', close_all='\u{eac1}', cloud='\u{ebaa}',
  cloud_download='\u{eac2}', cloud_upload='\u{eac3}', code='\u{eac4}',
  collapse_all='\u{eac5}', color_mode='\u{eac6}', combine='\u{ebb6}',
  comment='\u{ea6b}', comment_discussion='\u{eac7}', compass='\u{ebd5}',
  compass_active='\u{ebd7}', compass_dot='\u{ebd6}', copy='\u{ebcc}',
  credit_card='\u{eac9}', dash='\u{eacc}', dashboard='\u{eacd}',
  database='\u{eace}', debug='\u{ead8}', debug_all='\u{ebdc}',
  debug_alt='\u{eb91}', debug_alt_small='\u{eba8}',
  debug_breakpoint_conditional='\u{eaa7}',
  debug_breakpoint_conditional_unverified='\u{eaa6}',
  debug_breakpoint_data='\u{eaa9}',
  debug_breakpoint_data_unverified='\u{eaa8}',
  debug_breakpoint_function='\u{eb88}',
  debug_breakpoint_function_unverified='\u{eb87}',
  debug_breakpoint_log='\u{eaab}', debug_breakpoint_log_unverified='\u{eaaa}',
  debug_breakpoint_unsupported='\u{eb8c}', debug_console='\u{eb9b}',
  debug_continue='\u{eacf}', debug_continue_small='\u{ebe0}',
  debug_coverage='\u{ebdd}', debug_disconnect='\u{ead0}',
  debug_line_by_line='\u{ebd0}', debug_pause='\u{ead1}',
  debug_rerun='\u{ebc0}', debug_restart='\u{ead2}',
  debug_restart_frame='\u{eb90}', debug_reverse_continue='\u{eb8e}',
  debug_stackframe='\u{eb8b}', debug_stackframe_active='\u{eb89}',
  debug_stackframe_dot='\u{eb8a}', debug_start='\u{ead3}',
  debug_step_back='\u{eb8f}', debug_step_into='\u{ead4}',
  debug_step_out='\u{ead5}', debug_step_over='\u{ead6}',
  debug_stop='\u{ead7}', desktop_download='\u{ea78}',
  device_camera='\u{eada}', device_camera_video='\u{ead9}',
  device_mobile='\u{eadb}', diff='\u{eae1}', diff_added='\u{eadc}',
  diff_ignored='\u{eadd}', diff_modified='\u{eade}', diff_removed='\u{eadf}',
  diff_renamed='\u{eae0}', discard='\u{eae2}', edit='\u{ea73}',
  editor_layout='\u{eae3}', ellipsis='\u{ea7c}', empty_window='\u{eae4}',
  error='\u{ea87}', exclude='\u{eae5}', expand_all='\u{eb95}',
  export='\u{ebac}', extensions='\u{eae6}', eye='\u{ea70}',
  eye_closed='\u{eae7}', feedback='\u{eb96}', file='\u{ea7b}',
  file_binary='\u{eae8}', file_code='\u{eae9}', file_media='\u{eaea}',
  file_pdf='\u{eaeb}', file_submodule='\u{eaec}',
  file_symlink_directory='\u{eaed}', file_symlink_file='\u{eaee}',
  file_zip='\u{eaef}', files='\u{eaf0}', filter='\u{eaf1}',
  filter_filled='\u{ebce}', flame='\u{eaf2}', fold='\u{eaf5}',
  fold_down='\u{eaf3}', fold_up='\u{eaf4}', folder='\u{ea83}',
  folder_active='\u{eaf6}', folder_library='\u{ebdf}',
  folder_opened='\u{eaf7}', gear='\u{eaf8}', gift='\u{eaf9}', gist='\u{eafb}',
  gist_secret='\u{eafa}', git_commit='\u{eafc}', git_compare='\u{eafd}',
  git_merge='\u{eafe}', git_pull_request='\u{ea64}',
  git_pull_request_closed='\u{ebda}', git_pull_request_create='\u{ebbc}',
  git_pull_request_draft='\u{ebdb}', github='\u{ea84}',
  github_action='\u{eaff}', github_alt='\u{eb00}', github_inverted='\u{eba1}',
  globe='\u{eb01}', go_to_file='\u{ea94}', grabber='\u{eb02}',
  graph='\u{eb03}', graph_left='\u{ebad}', graph_line='\u{ebe2}',
  graph_scatter='\u{ebe3}', gripper='\u{eb04}', group_by_ref_type='\u{eb97}',
  heart='\u{eb05}', history='\u{ea82}', home='\u{eb06}',
  horizontal_rule='\u{eb07}', hubot='\u{eb08}', inbox='\u{eb09}',
  info='\u{ea74}', inspect='\u{ebd1}', issue_draft='\u{ebd9}',
  issue_reopened='\u{eb0b}', issues='\u{eb0c}', italic='\u{eb0d}',
  jersey='\u{eb0e}', json='\u{eb0f}', kebab_vertical='\u{eb10}',
  key='\u{eb11}', law='\u{eb12}', layers='\u{ebd2}', layers_active='\u{ebd4}',
  layers_dot='\u{ebd3}', layout='\u{ebeb}', library='\u{eb9c}',
  lightbulb='\u{ea61}', lightbulb_autofix='\u{eb13}', link='\u{eb15}',
  link_external='\u{eb14}', list_filter='\u{eb83}', list_flat='\u{eb84}',
  list_ordered='\u{eb16}', list_selection='\u{eb85}', list_tree='\u{eb86}',
  list_unordered='\u{eb17}', live_share='\u{eb18}', loading='\u{eb19}',
  location='\u{eb1a}', lock='\u{ea75}', lock_small='\u{ebe7}',
  magnet='\u{ebae}', mail='\u{eb1c}', mail_read='\u{eb1b}',
  markdown='\u{eb1d}', megaphone='\u{eb1e}', mention='\u{eb1f}',
  menu='\u{eb94}', merge='\u{ebab}', milestone='\u{eb20}', mirror='\u{ea69}',
  mortar_board='\u{eb21}', move='\u{eb22}', multiple_windows='\u{eb23}',
  mute='\u{eb24}', new_file='\u{ea7f}', new_folder='\u{ea80}',
  newline='\u{ebea}', no_newline='\u{eb25}', note='\u{eb26}',
  notebook='\u{ebaf}', notebook_template='\u{ebbf}', octoface='\u{eb27}',
  open_preview='\u{eb28}', organization='\u{ea7e}', output='\u{eb9d}',
  package='\u{eb29}', paintcan='\u{eb2a}', pass='\u{eba4}',
  pass_filled='\u{ebb3}', person='\u{ea67}', person_add='\u{ebcd}',
  pie_chart='\u{ebe4}', pin='\u{eb2b}', pinned='\u{eba0}',
  pinned_dirty='\u{ebb2}', play='\u{eb2c}', play_circle='\u{eba6}',
  plug='\u{eb2d}', preserve_case='\u{eb2e}', preview='\u{eb2f}',
  primitive_square='\u{ea72}', project='\u{eb30}', pulse='\u{eb31}',
  question='\u{eb32}', quote='\u{eb33}', radio_tower='\u{eb34}',
  reactions='\u{eb35}', record='\u{eba7}', record_keys='\u{ea65}',
  redo='\u{ebb0}', references='\u{eb36}', refresh='\u{eb37}',
  regex='\u{eb38}', remote='\u{eb3a}', remote_explorer='\u{eb39}',
  remove='\u{eb3b}', replace='\u{eb3d}', replace_all='\u{eb3c}',
  reply='\u{ea7d}', repo='\u{ea62}', repo_clone='\u{eb3e}',
  repo_force_push='\u{eb3f}', repo_forked='\u{ea63}', repo_pull='\u{eb40}',
  repo_push='\u{eb41}', report='\u{eb42}', request_changes='\u{eb43}',
  rocket='\u{eb44}', root_folder='\u{eb46}', root_folder_opened='\u{eb45}',
  rss='\u{eb47}', ruby='\u{eb48}', run_above='\u{ebbd}', run_all='\u{eb9e}',
  run_below='\u{ebbe}', run_errors='\u{ebde}', save='\u{eb4b}',
  save_all='\u{eb49}', save_as='\u{eb4a}', screen_full='\u{eb4c}',
  screen_normal='\u{eb4d}', search='\u{ea6d}', search_stop='\u{eb4e}',
  server='\u{eb50}', server_environment='\u{eba3}', server_process='\u{eba2}',
  settings='\u{eb52}', settings_gear='\u{eb51}', shield='\u{eb53}',
  sign_in='\u{ea6f}', sign_out='\u{ea6e}', smiley='\u{eb54}',
  sort_precedence='\u{eb55}', source_control='\u{ea68}',
  split_horizontal='\u{eb56}', split_vertical='\u{eb57}', squirrel='\u{eb58}',
  star_empty='\u{ea6a}', star_full='\u{eb59}', star_half='\u{eb5a}',
  stop_circle='\u{eba5}', symbol_array='\u{ea8a}', symbol_boolean='\u{ea8f}',
  symbol_class='\u{eb5b}', symbol_color='\u{eb5c}',
  symbol_constant='\u{eb5d}', symbol_enum='\u{ea95}',
  symbol_enum_member='\u{eb5e}', symbol_event='\u{ea86}',
  symbol_field='\u{eb5f}', symbol_file='\u{eb60}',
  symbol_interface='\u{eb61}', symbol_key='\u{ea93}',
  symbol_keyword='\u{eb62}', symbol_method='\u{ea8c}', symbol_misc='\u{eb63}',
  symbol_namespace='\u{ea8b}', symbol_numeric='\u{ea90}',
  symbol_operator='\u{eb64}', symbol_parameter='\u{ea92}',
  symbol_property='\u{eb65}', symbol_ruler='\u{ea96}',
  symbol_snippet='\u{eb66}', symbol_string='\u{eb8d}',
  symbol_structure='\u{ea91}', symbol_variable='\u{ea88}', sync='\u{ea77}',
  sync_ignored='\u{eb9f}', table='\u{ebb7}', tag='\u{ea66}',
  tasklist='\u{eb67}', telescope='\u{eb68}', terminal='\u{ea85}',
  terminal_bash='\u{ebca}', terminal_cmd='\u{ebc4}',
  terminal_debian='\u{ebc5}', terminal_linux='\u{ebc6}',
  terminal_powershell='\u{ebc7}', terminal_tmux='\u{ebc8}',
  terminal_ubuntu='\u{ebc9}', text_size='\u{eb69}', three_bars='\u{eb6a}',
  thumbsdown='\u{eb6b}', thumbsup='\u{eb6c}', tools='\u{eb6d}',
  trash='\u{ea81}', triangle_down='\u{eb6e}', triangle_left='\u{eb6f}',
  triangle_right='\u{eb70}', triangle_up='\u{eb71}', twitter='\u{eb72}',
  type_hierarchy='\u{ebb9}', type_hierarchy_sub='\u{ebba}',
  type_hierarchy_super='\u{ebbb}', unfold='\u{eb73}',
  ungroup_by_ref_type='\u{eb98}', unlock='\u{eb74}', unmute='\u{eb75}',
  unverified='\u{eb76}', variable_group='\u{ebb8}', verified='\u{eb77}',
  verified_filled='\u{ebe9}', versions='\u{eb78}', vm='\u{ea7a}',
  vm_active='\u{eb79}', vm_connect='\u{eba9}', vm_outline='\u{eb7a}',
  vm_running='\u{eb7b}', wand='\u{ebcf}', warning='\u{ea6c}',
  watch='\u{eb7c}', whitespace='\u{eb7d}', whole_word='\u{eb7e}',
  window='\u{eb7f}', word_wrap='\u{eb80}', workspace_trusted='\u{ebc1}',
  workspace_unknown='\u{ebc3}', workspace_untrusted='\u{ebc2}',
  zoom_in='\u{eb81}', zoom_out='\u{eb82}',
}

-- Extras from the Font Awesome (nf-fa-*), Material Design (nf-md-*) and
-- Octicons (nf-oct-*) sets in the same bundled font, each proven to draw on
-- 2026-09-29. Octicons are GitHub's, closest in style to codicons. To add one:
-- take its name from nerdfonts.com/cheat-sheet, check that
--   wezterm ls-fonts --text <glyph>
-- says it comes from "Symbols Nerd Font Mono", then add a line here.
local EXTRA_ICONS = {
  anchor = '\u{f13d}', ship = '\u{f21a}',
  helm = '\u{f0833}',           -- md ship_wheel
  bolt = '\u{f0e7}', crosshairs = '\u{f05b}', cube = '\u{f1b2}',
  crown = '\u{f01a5}',          -- md
  flask = '\u{f0c3}', gavel = '\u{f0e3}', map = '\u{f279}', sun = '\u{f185}',
  snake = '\u{f150e}',          -- md; the codicon snake is newer than this font
  strikethrough = '\u{f521}',   -- oct; so is the codicon strikethrough
  jet_fighter = '\u{f0fb}',     -- fa
  spider = '\u{f11ea}',         -- md
  soda = '\u{f1071}',           -- md bottle_soda_classic: the contour bottle
  bird = '\u{f15c6}',           -- md; stands in for a raven
  brain = '\u{f09d1}',          -- md
  snowflake = '\u{f0717}',      -- md
  microscope = '\u{f0654}',     -- md
  airplane_landing = '\u{f05d4}', -- md; proven to draw 2026-11-01 on Linux
  crystal_ball = '\u{f0b2f}',   -- md; these three proven 2026-11-02
  torch = '\u{f1606}',          -- md
  radar = '\u{f0437}',          -- md
  pirate = '\u{f0a08}',         -- md; proven 2026-11-02
  ghost = '\u{f02a0}',          -- md; proven 2026-11-02
  incognito = '\u{f05f9}',      -- md; proven 2026-11-09
  pen_ruler = '\u{ee76}',       -- fa; proven 2026-11-10
  strategy = '\u{f11d6}',       -- md; proven 2026-11-12
  feather = '\u{f06d3}',        -- md; proven 2026-11-16
  spear = '\u{f1845}',          -- md; proven 2026-11-16
  sunrise = '\u{f059c}',        -- md weather_sunset_up; proven 2026-11-16
  pistol = '\u{f0703}',         -- md; proven 2026-11-17
  steering = '\u{f04d4}',       -- md; proven 2026-11-16
  scale_balance = '\u{f05d1}',  -- md; codepoint from glyphnames.json 2026-11-18
  multiplication_box = '\u{f0383}', -- md; built-in font draws it (ls-fonts 2026-11-19)
  police_badge = '\u{f1167}',   -- md; built-in font draws it (ls-fonts 2026-11-19)
  building_columns = '\u{f19c}', -- fa; built-in font draws it (ls-fonts 2026-11-20)
  -- md, 2026-11-23: each codepoint's glyph name read back from the bundled
  -- font by `wezterm ls-fonts --text` (md-metronome, md-sun_clock, ...).
  metronome = '\u{f07da}', sun_clock = '\u{f1a77}', angle_acute = '\u{f0937}',
  saw_blade = '\u{f0e61}', movie_roll = '\u{f07de}', clock_digital = '\u{f0e97}',
  dolphin = '\u{f18b4}', printer = '\u{f042a}',
  penguin = '\u{f0ec0}', bow_tie = '\u{f0678}', routes = '\u{f046a}',
  chess_knight = '\u{f0858}',
  dice_five = '\u{f01ce}', coins = '\u{ede8}',
  -- md, 2026-12-08, Mint's and SEELE_05's Claude seats; names read back the
  -- same way. currency_gbp draws a little wider than a cell (advance 14.7
  -- against 11.25); the fancy bar lays it out by its advance.
  currency_gbp = '\u{f01ae}', cogs = '\u{f08d6}', poker_chip = '\u{f0830}',
  circle_double = '\u{f0e95}', stamper = '\u{f0d39}', bowl = '\u{f028e}',
  chart_bell_curve_cumulative = '\u{f0fa7}', script_text = '\u{f0bc2}',
  gauge = '\u{f029a}',
  -- md, 2026-12-09, Nerv_05/unicity; name read back the same way. Draws a
  -- little wider than a cell (advance 12.75), as currency_gbp does.
  lock_open_check = '\u{f139c}',
  -- md, 2026-12-11, Tabgha/ion-47; name read back the same way (md-atom,
  -- advance 10.07, inside a cell).
  atom = '\u{f0768}',
}

local NO_ICON = '\u{ea71}'   -- circle-filled: an agent with no line below
local BAD_ICON = '?'         -- a name found in neither table, drawn in red

-- ---------------------------------------------------------------------------
-- AGENT_LOOKS -- the one list. Key is "repo/agent", as in the ALT+A picker.
--   icon   a name from CODICONS or EXTRA_ICONS
--   color  a name from COLOR_NAMES, or any '#rrggbb'
-- A misspelled icon shows as a red ? on its tab; a bad color falls back to
-- the agent's own. Both are logged -- CTRL+SHIFT+L opens the debug overlay.
--
-- Seeded 2026-09-29 from the Cursor profiles in each repo's .vscode, which
-- are no longer read. Where Cursor's name has no glyph in this font, the
-- nearest one that does: brush -> paintcan, pencil -> edit, star ->
-- star-empty, target -> crosshairs, vr -> cube, hammer -> gavel, zap -> bolt.
-- ---------------------------------------------------------------------------
local AGENT_LOOKS = {
  ['AAA_Wunder/hornet']        = { icon = 'repo-force-push', color = 'yellow' },
  ['AAA_Wunder/saratoga']      = { icon = 'paintcan',        color = 'red' },
  ['AAA_Wunder/sears']         = { icon = 'strikethrough',   color = '#3fbf9f' }, -- codex; sea green
  ['AAA_Wunder/wildcat']       = { icon = 'shield',          color = 'green' },

  -- Chief of Section 9, the Ark's delegation hub: the org chart. Olive for
  -- his army years -- and a gap on this bar, measured 2026-10-13.
  ['Ark/aramaki']              = { icon = 'organization',    color = '#a6b16e' }, -- codex
  ['Ark/cartographer']         = { icon = 'map',             color = 'blue' },
  ['Ark/gendo']                = { icon = 'eye',             color = 'magenta' },

  ['Armament_Grid/hazop']      = { icon = 'radio-tower',     color = 'green' },
  ['Armament_Grid/misato']     = { icon = 'crosshairs',      color = 'red' },
  -- Tactical, 2026-11-23: misato's two, in her red's family, each shifted
  -- into a gap. Penpen, the Foreman, is the other resident of her quarters:
  -- a penguin, in the vermilion of his crest (dE 19.8, nearest
  -- Ghostline_03/telecine; 20.4 from misato), contrast 4.5. Bowtie, the
  -- Berater, runs the bow-tie analysis -- threats, barriers, worst case: a
  -- bow tie, in a muted rose for the quiet read-only seat (dE 21.0, nearest
  -- Vist_Foundation/minerva), contrast 4.3.
  ['Armament_Grid/bowtie']     = { icon = 'bow-tie',         color = '#b88088' },
  ['Armament_Grid/penpen']     = { icon = 'penguin',         color = '#f86040' },
  -- Centcom, 2026-11-23: hazop's green and venator's yellow. Pathfinder, the
  -- Berater, walks a claim hop by hop to its outside witness: a route, in
  -- the olive drab between the two -- muted for the read-only seat, as
  -- bowtie's is (dE 18.9, nearest Project2505/karatsuba), contrast 4.1.
  ['Armament_Grid/pathfinder'] = { icon = 'routes',          color = '#689830' },
  -- Codex, Tactical, 2026-11-23. Sylia Stingray founded the Knight Sabers:
  -- the chess knight. Her hardsuit's blue, his ask, sampled from his
  -- screenshot (#2384b4) and lifted one step in lightness to read on the
  -- grey plate (contrast 3.35 -> 4.27). Nearest Ghostline_02/bluebox,
  -- dE 15.9; aldus gave up his Adriatic blue for it (was dE 6 away).
  ['Armament_Grid/sylia']      = { icon = 'chess-knight',    color = '#2897ce' }, -- codex
  ['Armament_Grid/venator']    = { icon = 'move',            color = 'yellow' },

  ['Geburah/ritsuko-3']        = { icon = 'flame',           color = 'red' },
  ['Geburah/sofer']            = { icon = 'edit',            color = 'cyan' },

  -- Ghostline_02. Bluebox is the phreaker's box, an in-band tone: a pulse,
  -- in blue. Vblank is the gap between frames: a monitor, in CRT phosphor
  -- green. 0xWIRE takes the plug, and lilac -- the widest gap left on this
  -- bar. Colors measured 2026-10-16. All three moved from Ghostline_01:
  -- 0xWIRE 2026-10-23, Bluebox and Vblank 2026-10-26.
  ['Ghostline_02/0xWIRE']      = { icon = 'plug',            color = '#e2b6fb' }, -- codex
  ['Ghostline_02/bluebox']     = { icon = 'pulse',           color = '#63b0fa' },
  ['Ghostline_02/vblank']      = { icon = 'vm',              color = '#68e9a5' },

  -- Ghostline_03, 2026-11-23, film to tape to print. Each color is the
  -- widest gap on the bar inside its theme's hue band, picked one after
  -- another so the eight new seats (with Project2506's) keep apart too.
  -- Telecine, the film transfer: a reel, in the orange of a negative's base
  -- (dE 26.2, nearest Nerv_04/fire-starter, contrast 4.1). Timecode, the
  -- frame's address: a digital clock, in a tape deck's VFD aqua (dE 22.9,
  -- nearest AAA_Wunder/sears, contrast 10.3). Aldus Manutius's printer's
  -- mark was the anchor and dolphin: the dolphin, in Venetian lagoon teal
  -- (dE 20.8, nearest Nerv_04/logicoma-1, contrast 4.4; was Adriatic blue
  -- until Armament_Grid/sylia took that blue). Caxton, England's first printer: a
  -- printer, in process magenta -- the widest gap on the bar (dE 29.9,
  -- nearest HALO/foehammer, contrast 4.0).
  ['Ghostline_03/aldus']       = { icon = 'dolphin',         color = '#10a0a0' }, -- codex
  ['Ghostline_03/caxton']      = { icon = 'printer',         color = '#f830b0' }, -- codex
  ['Ghostline_03/telecine']    = { icon = 'movie-roll',      color = '#f85008' },
  ['Ghostline_03/timecode']    = { icon = 'clock-digital',   color = '#08f8e0' },

  ['Gungnir/celox']            = { icon = 'terminal-bash',   color = '#f0a04b' },
  -- The fleet's supply line, commit to wheel to running process: a package.
  -- Vermilion, the legion's red, and a gap on this bar, measured 2026-10-19.
  ['Gungnir/centurion']        = { icon = 'package',         color = '#fe8c65' },
  -- Odin's raven of memory: the system's memory. Ice, the blue sheen on a
  -- raven's black -- and the widest gap left on this bar, 2026-10-22.
  ['Gungnir/muninn']           = { icon = 'bird',            color = '#65e4e9' },
  -- Codex, 2026-11-02. Gungnir's independent reviewer: a cipher's key, for
  -- the read that opens a plan to the machine. Pale green, the widest gap
  -- left (dE 20.5, nearest Ark/aramaki).
  ['Gungnir/cypher']           = { icon = 'key',             color = '#c8ec8f' }, -- codex

  -- Codex. Foe Hammer, the Pelican pilot: she brings it in to land, and
  -- HALO's work is landing data safely. Fuchsia pink, the widest gap left
  -- among the pinks (CIELAB dE 21, nearest Ark/gendo), inactive contrast
  -- 3.31, measured 2026-11-01.
  -- Muse, 2026-11-16, HALO's Foreman on Muse. Dawn is first light: the sun
  -- rising. Slate blue, his ask: the grey-blue sky before the sun is up.
  -- The widest gap among the blue-greys (dE 18.9, nearest SEELE_02/anvil),
  -- contrast 4.1. Was rose, then two dusk bronzes -- too close to hoplite
  -- beside it, his eye, 2026-11-16.
  ['HALO/dawn']                = { icon = 'sunrise',         color = '#7c87bf' }, -- muse
  ['HALO/foehammer']          = { icon = 'airplane-landing', color = '#fc70fe' }, -- codex
  -- 2026-11-16, HALO's Foreman. The hoplite fought with the dory, his
  -- spear. Bronze, the hoplite's armour: the widest gap among the bronzes
  -- that still reads unfocused (dE 22.4, nearest Ark/aramaki), contrast 4.6.
  ['HALO/hoplite']             = { icon = 'spear',           color = '#b28f50' },
  ['HALO/orbital']            = { icon = 'telescope',       color = 'cyan' },
  ['HALO/reaper']              = { icon = 'squirrel',        color = 'yellow' },

  ['Magi_1/balthasar-2']       = { icon = 'bold',            color = 'blue' },
  ['Magi_1/casper-3']          = { icon = 'remote',          color = 'magenta' },
  ['Magi_1/melchior-1']        = { icon = 'beaker',          color = 'green' },

  -- Mint, 2026-12-08: the coin metals beside wyon's gold, and the works.
  -- Gaps from here on are CIEDE2000 (dE00), each against the whole bar:
  -- CIE76 called two vivid greens 22 apart that dE00, and the eye, put at
  -- 4. The good gaps on this bar run 9 to 13 in dE00.
  -- Gresham told a queen that bad money drives out good: the pound, in
  -- sterling silver (dE00 12.6, nearest SEELE_05/degroot), contrast 6.6.
  -- Rennie set out the Royal Mint's machinery: cogs, in cast iron (11.9,
  -- nearest SEELE_04/flask), contrast 5.1. Their Bahnen: planchet is the
  -- blank before its face, a rimmed disc, in bright copper (10.9, nearest
  -- Nerv_Branch02/coke), contrast 9.2. Moneyer struck the coin and set his
  -- mark on it: a stamper, in old gold (9.9, nearest Gungnir/celox),
  -- contrast 5.1. Cupel, the fire assay's cup: a bowl, in a dulled ember,
  -- muted for the read-only Berater (12.5, nearest Nerv_04/fire-starter),
  -- contrast 4.0.
  ['Mint/cupel']               = { icon = 'bowl',            color = '#c07848' },
  ['Mint/gresham']             = { icon = 'currency-gbp',    color = '#b8b0b8' },
  ['Mint/moneyer']             = { icon = 'stamper',         color = '#d09000' },
  ['Mint/planchet']            = { icon = 'circle-double',   color = '#f8c8a8' },
  ['Mint/rennie']              = { icon = 'cogs',            color = '#88a0a0' },
  -- Wyon, the Mint engraver. A stack of struck gold coins.
  ['Mint/wyon']                = { icon = 'coins',           color = '#e8d070' }, -- codex

  -- Nerv_04, the oracle ground, 2026-11-02. Colours measured in CIELAB
  -- against the whole bar, picked one after another so the three keep
  -- apart too.
  -- 3jane commands an oracle that forecasts before the world answers: a
  -- crystal ball. Periwinkle, the gap among the violets (dE 18, nearest
  -- Ghostline_02/0xWIRE). Whitened 2026-11-19, his ask: #a8adfc was hard to
  -- see on the grey plate. Now #c3bdff, contrast 6.7 -> 8.0. Periwinkle
  -- can't get lighter without going paler, so the gap fell to 11.9
  -- (nearest Nerv_Branch01/balthasar-5); 31.6 from kusanagi beside her.
  ['Nerv_04/3jane']            = { icon = 'crystal-ball',    color = '#c3bdff' },
  -- The hand that lights the spark: a torch, not a flame (four tabs already
  -- carry the flame). Torch orange (dE 18, nearest Gungnir/celox).
  ['Nerv_04/fire-starter']     = { icon = 'torch',           color = '#ff893c' },
  -- The observer: Kalman filters were made for tracking, radar their
  -- classic home. Radar-screen green, the widest gap left (dE 30).
  ['Nerv_04/kalman']           = { icon = 'radar',           color = '#6efd55' },
  -- 2026-11-09, the Opus Faktor. Was incognito (the Major under thermoptic
  -- camouflage); since 2026-11-19 she carries togusa's pistol, his ask.
  -- Her hair's lilac, nudged toward purple the same day, his ask: #ffa5f7
  -- -> #f69fff (dE 7.8), gap 16.3 (nearest Nerv_Branch01/casper-6, was
  -- 17.3), contrast 7.5. Further purple runs into casper-6 and 0xWIRE.
  ['Nerv_04/kusanagi']         = { icon = 'pistol',          color = '#f69fff' },
  -- Codex succession. Puppetmaster carries the gold ghost to the trade ground.
  ['Nerv_04/logicoma-1']       = { icon = 'gear',             color = '#80c4cc' },
  -- 2026-11-17, the Foreman, "the Legwork". Was the pistol; it went to
  -- kusanagi 2026-11-19. Togusa is the ex-cop of Section 9: a police badge.
  -- Cartridge brass, the widest gap left that isn't a green beside
  -- kalman's (dE 20.5, nearest Nerv_Branch01/tomcat), contrast 6.1.
  ['Nerv_04/togusa']           = { icon = 'police-badge',    color = '#bfac00' },
  -- 2026-11-18, the Foreman. A Lyapunov function proves a system settles to
  -- equilibrium: a balance scale. Violet, the widest gap left that still
  -- reads on an inactive tab (dE 28.5, nearest HALO/foehammer), contrast 4.0.
  ['Nerv_05/lyapunov']         = { icon = 'scale-balance',   color = '#a46afb' },
  ['Nerv_05/puppetmaster']     = { icon = 'ghost',           color = '#f2e264' }, -- codex
  -- 2026-12-09, the Director. Shannon's unicity distance is the least
  -- ciphertext at which one reading is left: the lock open, and checked.
  -- In clear glass for en clair, the plaintext -- the widest gap on the bar
  -- (dE00 11.6, even between Project2503/wintermute, SEELE_04/flask,
  -- Gungnir/muninn), contrast 11.7.
  ['Nerv_05/unicity']          = { icon = 'lock-open-check', color = '#b8f8e8' },

  ['Nerv_Branch01/hopper']     = { icon = 'bug',             color = 'cyan' },
  ['Nerv_Branch01/knox']       = { icon = 'anchor',          color = 'yellow' },
  ['Nerv_Branch01/lexington']  = { icon = 'ship',            color = 'blue' },
  ['Nerv_Branch01/phantom']    = { icon = 'circuit-board',   color = 'green' },
  ['Nerv_Branch01/sampson']    = { icon = 'helm',            color = 'magenta' },
  ['Nerv_Branch01/tomcat']     = { icon = 'github',          color = '#f5b731' }, -- codex; ginger tabby

  -- Branch-01's MAGI, the second trinity: each wears its Magi_1 namesake's
  -- hue family, shifted into a gap on this bar (measured 2026-10-25).
  -- Melchior-4 the Scientist, measurement: a microscope. Balthasar-5 the
  -- Mother, the halt: stop. Casper-6 the Woman, the push: play.
  ['Nerv_Branch01/melchior-4'] = { icon = 'microscope',      color = '#b5e850' },
  ['Nerv_Branch01/balthasar-5'] = { icon = 'stop-circle',     color = '#b1c6fa' },
  ['Nerv_Branch01/casper-6']   = { icon = 'play',            color = '#c397fb' },

  -- Hellcat a fighter; Widow the spider the P-61 was named for; Coke the
  -- bottle (first tried as 'verified', his independent check). Colors: the
  -- three widest gaps left on this bar, measured 2026-10-20 -- the sand one
  -- went to Coke, as caramel.
  ['Nerv_Branch02/coke']       = { icon = 'soda',            color = '#f0cd8e' }, -- codex
  ['Nerv_Branch02/hellcat']    = { icon = 'jet-fighter',     color = '#a4b43e' },
  ['Nerv_Branch02/widow']      = { icon = 'spider',          color = '#deb5cf' },

  ['Nerv_Branch03/kyoko']      = { icon = 'star-empty',      color = 'red' },
  ['Nerv_Branch03/langley']    = { icon = 'paintcan',        color = 'green' },
  ['Nerv_Branch03/vashti']     = { icon = 'octoface',        color = 'blue' },

  ['Nerv_HQ/alaya']            = { icon = 'book',            color = 'blue' },
  ['Nerv_HQ/kanuka']           = { icon = 'rocket',          color = 'green' },

  ['Pribnow_Box/alice']        = { icon = 'cube',            color = 'blue' },
  -- Azure's big A, the icon he had in Cursor, 2026-11-03. Was 'tools'.
  ['Pribnow_Box/anaheim']      = { icon = 'azure',           color = 'green' }, -- codex since 2026-11-03
  -- 2026-11-16, the Foreman: "the Helm", who drives the Simulation Chamber
  -- along its course. A steering wheel (sampson already has the ship's
  -- wheel). Rose, the widest gap left outside the greens (dE 22.1, nearest
  -- Project2503/neuromancer), contrast 4.6 -- a green sat farther out, but
  -- would have stood beside anaheim's.
  ['Pribnow_Box/mirai']        = { icon = 'steering',        color = '#f2618d' },

  -- Caliper, Metron's twin: a span between two jaws, the
  -- dimension line. Copper, the instrument-maker's metal -- and the widest
  -- gap left on this bar once Metron and Aramaki were in, 2026-10-16.
  ['Project2502/caliper']      = { icon = 'arrow-both',      color = '#de9c81' }, -- codex

  -- Gibson's pair, two halves of one AI: Wintermute a snowflake in frost,
  -- Neuromancer a brain in neon pink -- near-opposite hues, both gaps on
  -- this bar, measured 2026-10-23.
  ['Project2503/neuromancer']  = { icon = 'brain',           color = '#fc82c7' }, -- codex
  ['Project2503/wintermute']   = { icon = 'snowflake',       color = '#b1e4b3' },

  -- 2026-11-19, the Foreman, launched from his Instruktion. Karatsuba's
  -- trick is a faster multiplication: a times sign, boxed so it can't pass
  -- for the tab's close x. Leaf green, a slight step from the plain green
  -- his dot wore (dE 13.7 from #80d467), and 24+ from every other color on
  -- the bar (nearest serina/serina), 27 from vernier beside him.
  -- Inactive contrast 5.6.
  ['Project2505/karatsuba']    = { icon = 'multiplication-box', color = '#64b838' },

  -- Metron, Greek for measure: a ruler. The rose was measured too -- of every
  -- color that stays readable on an unfocused tab, the one farthest (CIELAB)
  -- from all the others on this bar, 2026-10-13. Moved from Project2501,
  -- 2026-10-23.
  ['Project2505/metron']       = { icon = 'symbol-ruler',    color = '#fa99b7' }, -- codex
  -- 2026-11-10, the Claude Faktor beside metron. The terminal pen, and a
  -- vernier is the fine scale that reads between a ruler's marks: pen and
  -- ruler. Sage green, the widest gap left (dE 19.4, nearest
  -- AAA_Wunder/wildcat). Her subagents parseval and ligature get no line.
  ['Project2505/vernier']      = { icon = 'pen-ruler',       color = '#73b971' },

  -- Project2506, 2026-11-23, the instruments of a fix; measured with
  -- Ghostline_03's, above. The sextant sights an angle: an acute angle, in
  -- instrument brass (dE 19.3, nearest Nerv_04/togusa, contrast 4.1).
  -- Ramsden's dividing engine cut the scale: a toothed blade, in brass's
  -- verdigris (dE 23.2, nearest SEELE_04/flask, contrast 4.3). Huygens made
  -- the pendulum clock: a metronome's pendulum, in the violet of the sky he
  -- found Titan in (dE 18.6, nearest Nerv_Branch01/casper-6, contrast 4.1).
  -- A gnomon casts a sundial's shadow: a sundial, in pale sunlight (dE 20.2,
  -- nearest Nerv_Branch02/coke, contrast 12.2).
  ['Project2506/gnomon']       = { icon = 'sun-clock',       color = '#f8f0c8' }, -- codex
  ['Project2506/huygens']      = { icon = 'metronome',       color = '#a878c0' }, -- codex
  ['Project2506/ramsden']      = { icon = 'saw-blade',       color = '#689880' },
  ['Project2506/sextant']      = { icon = 'angle-acute',     color = '#a88810' },

  ['S2_Engine/alkahest']       = { icon = 'flame',           color = 'red' },
  ['S2_Engine/amestris']       = { icon = 'crown',           color = '#6f8ff5' }, -- Achaemenid lapis
  ['S2_Engine/hawkeye']        = { icon = 'eye',             color = 'yellow' },
  ['S2_Engine/hohenheim']      = { icon = 'beaker',          color = 'blue' },
  ['S2_Engine/hummingbird']    = { icon = 'twitter',         color = 'green' },   -- the codicon bird
  ['S2_Engine/sheska']         = { icon = 'book',            color = 'magenta' },
  ['S2_Engine/tensor']         = { icon = 'link',            color = 'cyan' },
  ['S2_Engine/xerxes']         = { icon = 'crown',           color = '#e6b450' }, -- Achaemenid gold; amestris's pair

  ['SEELE_02/anvil']           = { icon = 'primitive-square', color = '#8fa1bd' }, -- codex; cold steel
  ['SEELE_02/cinder']          = { icon = 'flame',           color = 'yellow' },
  ['SEELE_02/sledge']          = { icon = 'tools',           color = 'red' },

  ['SEELE_03/didymus']         = { icon = 'eye',             color = 'cyan' },
  ['SEELE_03/klinker']         = { icon = 'shield',          color = 'white' },   -- codex

  -- Third of a set with anvil and klinker: steel, white, glass. Anvil's
  -- saturation, a step lighter, the hue turned from steel blue to glass green.
  ['SEELE_04/flask']           = { icon = 'flask',           color = '#a5cac5' }, -- codex; lab glass

  -- SEELE_05, Origin P, 2026-12-08, measured with Mint's (dE00, above).
  -- De Finetti priced a probability as the bet either side would take: a
  -- poker chip, in savage's lilac hue at full strength -- the widest gap
  -- on the bar by both measures (dE00 10.7, nearest Ark/gendo; CIE76 30.7),
  -- contrast 4.0. His Bahnen: Cantelli proved that the distribution you
  -- measure converges on the one that is there: the cumulative bell curve,
  -- in orchid (10.0, nearest Ghostline_02/0xWIRE), contrast 5.7. Todhunter
  -- read every source from Pascal to Laplace: a scroll, in parchment (11.0,
  -- nearest Nerv_Branch02/coke), contrast 7.9. DeGroot, the Berater, showed
  -- that calibration is not enough: a gauge, in a muted mauve for the
  -- read-only seat (12.2, nearest Armament_Grid/bowtie), contrast 4.2.
  ['SEELE_05/cantelli']        = { icon = 'chart-bell-curve-cumulative', color = '#c098c8' },
  ['SEELE_05/definetti']       = { icon = 'poker-chip',      color = '#f000f8' },
  ['SEELE_05/degroot']         = { icon = 'gauge',           color = '#988898' },
  -- Savage, Origin P. A five-pip die in pale lilac.
  ['SEELE_05/savage']          = { icon = 'dice-five',       color = '#e8d8f0' }, -- codex
  ['SEELE_05/todhunter']       = { icon = 'script-text',     color = '#d0c0a8' },

  -- Tabgha Base. El-Baz reads the lunar strata and Northcutt plots the return.
  -- Ion-47, 2026-12-11, studies the contact: an atom for the ion, in an ion
  -- drive's cyan (dE00 9.2, nearest Ghostline_03/aldus, contrast 6.2).
  ['Tabgha/el-baz']            = { icon = 'layers',          color = '#d0a880' }, -- codex
  ['Tabgha/ion-47']            = { icon = 'atom',            color = '#18c0c0' }, -- codex
  ['Tabgha/keel-lorenz']       = { icon = 'book',            color = 'white' },   -- codex
  ['Tabgha/northcutt']         = { icon = 'compass',         color = '#98a0f0' }, -- codex

  ['Tiferet/azael']           = { icon = 'gavel',           color = 'green' },
  ['Tiferet/baraqiel']         = { icon = 'bolt',            color = 'white' },
  ['Tiferet/kokabiel']         = { icon = 'telescope',       color = 'blue' },
  ['Tiferet/penemue']          = { icon = 'book',            color = 'magenta' },
  ['Tiferet/sariel']           = { icon = 'law',             color = 'cyan' },
  ['Tiferet/shamsiel']         = { icon = 'sun',             color = 'yellow' },

  ['Viper/viper']              = { icon = 'snake',           color = 'cyan' },

  -- Codex, 2026-11-20, Vist_Foundation's Chair: a temple front, Minerva's
  -- temple and the Foundation both (the owl went first, his ask). Taupe, his
  -- keep: of the colors that read on the grey plate (contrast 5.0), the
  -- muted one farthest from the bar (dE 23.5, nearest Project2502/caliper).
  ['Vist_Foundation/minerva']  = { icon = 'building-columns', color = '#a89888' }, -- codex

  -- Codex, in ~/corsair, 2026-11-02. A corsair is a privateer before she is
  -- an F4U, and the bar already flies two aircraft: a pirate. The F4U's sea
  -- blue was the obvious colour, but the blues are full (dE 14 from
  -- Ghostline_02/bluebox). Coral red is tied for the widest gap left
  -- (dE 20.5, nearest Gungnir/centurion).
  ['corsair/corsair']          = { icon = 'pirate',          color = '#fc8687' }, -- codex

  -- In ~/ritsuko since 2026-11-08; was Nerv_HQ/ritsuko. Same look.
  ['ritsuko/ritsuko']          = { icon = 'flame',           color = 'magenta' },

  -- Muse, in ~/serina, 2026-11-16: the Muse side's Instruktion author, so a
  -- quill. Emerald, his ask, and the widest gap among the greens (dE 21.4,
  -- nearest Project2505/vernier), inactive contrast 5.0. The darker teal
  -- #158c8c sits in a wider gap (dE 25.9) but reads dim when unfocused (3.4).
  ['serina/serina']            = { icon = 'feather',         color = '#00b25f' }, -- muse

  -- Gemini (agy), 2026-11-12, the first. Sumeragi is Celestial Being's
  -- tactical forecaster, who draws the plan before the sortie: a play
  -- diagram. Mint, the widest gap left (dE 18.5, nearest AAA_Wunder/wildcat).
  ['sumeragi/sumeragi']        = { icon = 'strategy',        color = '#6bfb90' }, -- gemini

  -- No line yet (plain dot): Pribnow_Box/marker.
}

-- Used when an agent has no line, or its color is bad: stable per agent.
local FALLBACK_COLORS = {
  '#80d467', '#9EDBFF', '#d670d6', '#29b8db',
  '#23d18b', '#f5f543', '#cc4040', '#7f95b8',
}

local function color_for(key)
  local sum = 0
  for i = 1, #key do sum = sum + key:byte(i) end
  return FALLBACK_COLORS[(sum % #FALLBACK_COLORS) + 1]
end

-- "repo/agent" -> { icon, color, icon_color? } -- icon_color only for the ?.
local function look_for(key)
  local look = AGENT_LOOKS[key]
  local style = { icon = NO_ICON, color = color_for(key) }
  if type(look) ~= 'table' then return style end

  if look.icon ~= nil then
    local id = (tostring(look.icon):gsub('-', '_'))
    local glyph = CODICONS[id] or EXTRA_ICONS[id]
    if glyph then
      style.icon = glyph
    else
      style.icon, style.icon_color = BAD_ICON, COLOR_NAMES.red
      wezterm.log_warn('AGENT_LOOKS ' .. key .. ': no icon named "'
        .. tostring(look.icon) .. '"')
    end
  end

  if look.color ~= nil then
    local hex = COLOR_NAMES[look.color] or look.color
    if type(hex) == 'string' and hex:match('^#%x%x%x%x%x%x$') then
      style.color = hex
    else
      wezterm.log_warn('AGENT_LOOKS ' .. key .. ': no color named "'
        .. tostring(look.color) .. '"')
    end
  end
  return style
end

-- "repo/agent" -> { icon, color, icon_color? }, worked out the first time the
-- tab bar meets that agent. Needs no roster: AGENT_LOOKS is in this file.
local AGENT_STYLE = {}

local function style_for(key)
  local style = AGENT_STYLE[key]
  if not style then
    style = look_for(key)
    AGENT_STYLE[key] = style
  end
  return style
end

-- One agent into the roster. `key` is "repo/agent", `dir` is the folder under
-- ~ it starts in; `fresh` and `resume` are the two command lines that start
-- it -- `claude --agent x` / `... --resume`, `codex` / `codex resume`, or
-- `agy --project r --agent x` / `... --continue`.
--   roster.fresh   "repo/agent" -> argv to spawn it
--   roster.resume  "repo/agent" -> argv to spawn it at its resume list
--   roster.choices { { id = "repo/agent", label = "repo  agent" } }
local function add_agent(roster, key, dir, fresh, resume)
  -- Tag the pane with its identity before handing over to the agent, so
  -- the tab bar knows who lives there. base64 per WezTerm's own
  -- __wezterm_set_user_var; the tail keeps the tab alive after an exit.
  -- Two reports before handing over to the agent:
  --   SetUserVar  who lives in this pane, for the tab bar
  --   OSC 7       where it lives, so ALT+\\ splits land in the repo.
  -- bash -lc is non-interactive, so PROMPT_COMMAND never runs and neither
  -- report would happen on its own -- and Claude Code can hold the pane
  -- for hours without ever drawing a prompt.
  --
  -- Each agent runs in its own systemd scope, agent-<repo-agent>-<pid>.scope
  -- (celox, 2026-10-30, at Michael's word). systemd-oomd kills a whole scope
  -- at a time, and without this every WezTerm window's agents share one, so
  -- one kill would end the whole fleet. systemd-run --scope becomes the agent:
  -- same pid, same terminal, and its exit code comes back. The pid is this
  -- bash -lc's, which keeps the name unique. There's no `||` fallback: a
  -- fallback would relaunch an agent that exited non-zero. The
  -- `exec bash -l` tail stays in WezTerm's scope.
  local unit = (key:gsub('[^%w_.%-]', '-'))
  local function argv_for(command)
    return { '/bin/bash', '-lc', string.format(
      "printf '\\033]1337;SetUserVar=wtagent=%%s\\007' \"$(printf '%%s' '%s' | base64 -w0)\"; "
        .. "cd ~/%s && printf '\\033]7;file://%%s%%s\\007' \"$HOSTNAME\" \"$PWD\" && "
        .. 'systemd-run --user --scope --quiet --collect --unit="agent-%s-$$" -- '
        .. '%s; exec bash -l',
      key, dir, unit, command) }
  end
  -- A key seen twice keeps one line in the picker; the later launch wins.
  if not roster.fresh[key] then
    table.insert(roster.choices, { id = key, label = (key:gsub('/', '  ', 1)) })
  end
  roster.fresh[key] = argv_for(fresh)
  roster.resume[key] = argv_for(resume)
end

-- A fresh session is born named after its agent -- `--name` writes the same
-- custom-title record /rename does (proven 2026-10-01, Claude Code 2.1.287),
-- so there is no /rename to type. Resume passes no name: the session picked
-- there keeps whatever it is already called.
--
-- Every --agent launch carries the Proactive output style, on both lines, so
-- the two kinds of Claude seat -- Instruktion and --agent -- boot alike
-- (Michael, 2026-11-22). A seat started with --agent runs on its own prompt,
-- not Claude Code's, but the style still reaches it: its text arrives beside
-- the agent's prompt, and its one-line reminder with each turn (proven
-- 2026-11-22 on Claude Code 2.1.330 from a session's recorded request;
-- without the setting neither appears). It does not reach the subagents such
-- a seat starts. --settings is JSON in single quotes for bash -lc, as for the
-- Instruktion seats.
local function add_claude(roster, key, dir, name)
  local claude = 'claude --agent ' .. name
    .. " --settings '{\"outputStyle\":\"Proactive\"}'"
  add_agent(roster, key, dir, claude .. ' --name ' .. name, claude .. ' --resume')
end

-- ---------------------------------------------------------------------------
-- NOTICES -- when a key cannot do its job, say so in this window's tab bar,
-- in red, for ten seconds; and in the debug log (CTRL+SHIFT+L).
-- Not a Windows toast: WezTerm sends those as app id org.wezfurlong.wezterm,
-- which the portable nightly may never have registered -- unproven, so not
-- trusted to carry a failure.
-- ---------------------------------------------------------------------------
local notice_serial = 0

local function complain(window, text)
  wezterm.log_error(text)
  notice_serial = notice_serial + 1
  local mine = notice_serial
  window:set_right_status(wezterm.format {
    { Foreground = { Color = COLOR_NAMES.red } },
    { Text = ' ' .. text .. ' ' },
  })
  wezterm.time.call_after(10, function()
    if notice_serial == mine then window:set_right_status('') end
  end)
end

-- Wall-clock milliseconds since 1970. A Time object cannot be subtracted, so
-- it is formatted: chrono's %s is epoch seconds, %3f the milliseconds.
-- Proven 2026-10-08 on cab25161: a 13-digit integer.
local function now_ms()
  return tonumber(wezterm.time.now():format('%s%3f')) or 0
end

-- Every path a glob finds, or none -- a failure is logged, never raised.
--
-- TIMED, 2026-10-08: each glob crosses the WSL bridge, and a bridge that
-- stalls should be readable after the fact. Two lines per glob, in
--   C:\Users\Michael\.local\share\wezterm\wezterm-gui.exe-log-<pid>.txt
-- (one file per window's process, made on its first line; CTRL+SHIFT+L shows
-- the same lines live):
--   INFO  roster: <date> <pattern> start
--   WARN  roster: <pattern> took <ms> ms, <n> found
-- A "start" with no "took" after it is a glob that never came back. The file
-- stamps time but not date, so "start" carries the date. Healthy is ~20 ms.
local function glob(pattern)
  wezterm.log_info('roster: ' .. wezterm.time.now():format('%Y-%m-%d')
    .. ' ' .. pattern .. ' start')
  local began = now_ms()
  local ok, found = pcall(wezterm.glob, pattern)
  local took = now_ms() - began
  if ok and type(found) == 'table' then
    wezterm.log_warn(string.format('roster: %s took %d ms, %d found',
      pattern, took, #found))
    return found
  end
  wezterm.log_error(string.format('roster: cannot read %s after %d ms: %s',
    pattern, took, tostring(found)))
  return {}
end

-- Only lists what is really there: a seat whose file is gone would open a tab
-- that fails. Globs only -- ~/repos, each of HOME_REPOS, Codex -- no io.open:
-- io.open would block the window.
local function read_roster()
  local roster = { fresh = {}, resume = {}, choices = {} }

  for _, path in ipairs(glob(AGENTS_GLOB)) do
    local repo, name =
      path:match('repos[/\\]([^/\\]+)[/\\]%.claude[/\\]agents[/\\](.+)%.md$')
    if repo and name then
      add_claude(roster, repo .. '/' .. name, 'repos/' .. repo, name)
    end
  end

  for _, repo in ipairs(HOME_REPOS) do
    for _, path in ipairs(glob(HOME_DIR .. repo .. '/.claude/agents/*.md')) do
      local name = path:match('([^/\\]+)%.md$')
      if name then add_claude(roster, repo .. '/' .. name, repo, name) end
    end
  end

  -- repo -> the folder under ~ its Codex seat starts in. A HOME_REPOS repo
  -- is looked for in ~/<repo>.
  local codex_dirs = {}
  for _, path in ipairs(glob(REPOS_DIR .. '*/.codex/config.toml')) do
    local repo = path:match('repos[/\\]([^/\\]+)[/\\]%.codex[/\\]config%.toml$')
    if repo then codex_dirs[repo] = 'repos/' .. repo end
  end
  for _, repo in ipairs(HOME_REPOS) do
    if #glob(HOME_DIR .. repo .. '/.codex/config.toml') > 0 then
      codex_dirs[repo] = repo
    end
  end
  for _, key in ipairs(CODEX_SEATS) do
    local repo = key:match('^(.-)/')
    local dir = repo and codex_dirs[repo]
    if dir then add_agent(roster, key, dir, 'codex', 'codex resume') end
  end

  -- Codex seats with a launcher: the same folders, the file .codex/<name>.
  local home = {}
  for _, repo in ipairs(HOME_REPOS) do home[repo] = true end
  for _, key in ipairs(CODEX_LAUNCHERS) do
    local repo, name = key:match('^(.-)/(.+)$')
    if repo then
      local dir = home[repo] and repo or ('repos/' .. repo)
      local launcher = HOME_DIR .. dir .. '/.codex/' .. name
      if #glob(launcher) > 0 then
        add_agent(roster, key, dir, launcher, launcher .. ' resume')
      end
    end
  end

  -- Gemini: the same folders as Codex, ~/repos/<repo> or ~/<repo>.
  for _, key in ipairs(GEMINI_SEATS) do
    local repo, name = key:match('^(.-)/(.+)$')
    if repo then
      local dir = home[repo] and repo or ('repos/' .. repo)
      local file = HOME_DIR .. dir .. '/.agents/agents/' .. name
      if #glob(file .. '.md') > 0 or #glob(file .. '/agent.md') > 0 then
        local agy = 'env AGY_CLI_DISABLE_ESCAPE_SEQUENCE_OPTIMIZATIONS=1 agy --project '
          .. repo:lower() .. ' --agent ' .. name
        add_agent(roster, key, dir, agy, agy .. ' --continue')
      end
    end
  end

  -- Muse: the same folders again; the seat file is .muse/<name>.md.
  for _, key in ipairs(MUSE_SEATS) do
    local repo, name = key:match('^(.-)/(.+)$')
    if repo then
      local dir = home[repo] and repo or ('repos/' .. repo)
      if #glob(HOME_DIR .. dir .. '/.muse/' .. name .. '.md') > 0 then
        add_agent(roster, key, dir, 'muse', 'muse resume')
      end
    end
  end

  -- Claude seats from an Instruktion. Absolute paths, as the seat's own
  -- launch line has them; --settings is JSON in single quotes for bash -lc.
  for key, seat in pairs(CLAUDE_SEATS) do
    local repo, name = key:match('^(.-)/(.+)$')
    if repo then
      local dir = home[repo] and repo or ('repos/' .. repo)
      local root = HOME_DIR .. dir .. '/.claude/'
      local file = root .. 'instruktion/' .. name .. '.md'
      if #glob(file) > 0 then
        local claude = string.format(
          "claude --model %s --effort %s --settings '{\"autoMemoryDirectory\":\"%s\",\"outputStyle\":\"Proactive\"}'"
            .. ' --append-system-prompt-file %s',
          seat.model, seat.effort, root .. 'agent-memory/' .. name, file)
        add_agent(roster, key, dir, claude .. ' --name ' .. name, claude .. ' --resume')
      end
    end
  end

  -- One order for every picker: by repo, then agent. Codex seats land among
  -- their repo's Claude agents.
  table.sort(roster.choices, function(a, b) return a.id < b.id end)
  return roster
end

-- The roster as last read; nil until the first picker opens. An empty read
-- (WSL down) is not kept, so the next press tries again.
local ROSTER = nil

-- One roster, many pickers. The built-in launcher can only ever open a new
-- tab; this is an InputSelector, so where it lands -- and how the agent
-- starts -- is ours. `which` picks the fresh or the resume command lines.
-- No config.launch_menu any more: it must be filled at load, and load no
-- longer reads the roster -- so right-click on + lists no agents.
local function pick_agent(title, which, place)
  return wezterm.action_callback(function(window, pane)
    local roster = ROSTER or read_roster()
    if #roster.choices == 0 then
      complain(window, 'No agents found under ~/repos')
      return
    end
    ROSTER = roster
    window:perform_action(wezterm.action.InputSelector {
      title = title,
      fuzzy = true,
      fuzzy_description = 'Agent: ',
      choices = roster.choices,
      action = wezterm.action_callback(function(win, p, id)
        if not id then return end          -- cancelled
        local argv = roster[which][id]
        if argv then place(win, p, argv) end
      end),
    }, pane)
  end)
end

local function in_tab(window, pane, argv)
  window:perform_action(
    wezterm.action.SpawnCommandInNewTab { args = argv }, pane)
end

local AGENT_IN_TAB = pick_agent('Agents', 'fresh', in_tab)

-- Resume without the throwaway: `claude --resume` opens the picker before any
-- session exists, so no empty session is left behind the way a fresh start
-- followed by /resume leaves one.
local AGENT_RESUME_IN_TAB = pick_agent('Resume agent', 'resume', in_tab)

local AGENT_IN_SPLIT = pick_agent('Agents', 'fresh', function(window, pane, argv)
  window:perform_action(
    wezterm.action.SplitPane { direction = 'Right', command = { args = argv } },
    pane)
end)

-- ===========================================================================
-- TAB TITLES
--
-- An agent tab shows its icon and name in its own color. Anything else shows
-- the pane title, trimmed. Titles are kept short deliberately: on Windows a
-- long title overruns the fancy bar and swallows the window buttons
-- (wezterm issue #5014).
-- ===========================================================================
wezterm.on('format-tab-title', function(tab, tabs, panes, conf, hover, max_width)
  local pane = tab.active_pane
  local tag = pane.user_vars and pane.user_vars.wtagent
  local _, name = (tag or ''):match('^(.-)/(.+)$')
  local style = name and style_for(tag)

  local icon, text, color = '', '', nil
  if style then
    icon = style.icon .. ' '
    text = name
    color = style.color
  else
    text = pane.title or ''
    -- Measured and cut in screen cells, never bytes: a byte cut can split a
    -- multibyte character, and invalid UTF-8 makes WezTerm reject the whole
    -- title (1404 warnings in one session, 2026-09-22).
    if wezterm.column_width(text) > 18 then
      text = wezterm.truncate_right(text, 17) .. '\u{2026}'
    end
    color = tab.is_active and '#e2ded6' or '#85827d'
  end
  -- The icon wears the agent's color, except a misspelled one's red ?.
  local icon_color = (style and style.icon_color) or color

  if not tab.is_active then
    color = wezterm.color.parse(color):darken(0.25)
    icon_color = wezterm.color.parse(icon_color):darken(0.25)
  end

  return {
    { Foreground = { Color = '#5d5b58' } },
    { Text = ' ' .. tostring(tab.tab_index + 1) .. ': ' },
    { Foreground = { Color = icon_color } },
    { Text = icon },
    { Foreground = { Color = color } },
    { Text = text .. ' ' },
  }
end)

-- ===========================================================================
-- WINDOW TITLES -- what the Windows taskbar shows when you hover.
--
-- A window names itself after the repos of the agents living in it: all
-- Tiferet agents reads "Tiferet", a mix reads "Magi_1 · Tiferet". ALT+SHIFT+N
-- names it by hand instead -- for a team that isn't one repo. Enter an empty
-- name to hand it back to the automatic one.
--
-- The hand-given name is kept in wezterm.GLOBAL, not in the window's own
-- title: any pane can overwrite that with OSC 0/2, and Claude Code writes its
-- status there constantly (wezterm.org/config/lua/mux-window/get_title.html).
-- GLOBAL survives config reloads but not quitting WezTerm.
-- ===========================================================================
wezterm.GLOBAL.window_names = wezterm.GLOBAL.window_names or {}

wezterm.on('format-window-title', function(tab, pane, tabs, panes, conf)
  local names = wezterm.GLOBAL.window_names
  local named = names and names[tostring(tab.window_id)]
  if named and named ~= '' then return named end

  local seen, repos = {}, {}
  for _, t in ipairs(tabs) do
    for _, p in ipairs(t.panes or { t.active_pane }) do
      local tag = p.user_vars and p.user_vars.wtagent
      local repo = tag and tag:match('^(.-)/')
      if repo and not seen[repo] then
        seen[repo] = true
        table.insert(repos, repo)
      end
    end
  end
  if #repos > 0 then return table.concat(repos, ' · ') end
  return tab.active_pane.title    -- no agents here: WezTerm's usual title
end)

local NAME_WINDOW = wezterm.action.PromptInputLine {
  description = 'Name this window (empty = automatic, from its agents)',
  action = wezterm.action_callback(function(window, pane, line)
    if line == nil then return end   -- Esc
    local mux_window = window:mux_window()
    wezterm.GLOBAL.window_names[tostring(mux_window:window_id())] = line
    -- Setting the mux title makes WezTerm re-run format-window-title now,
    -- rather than at the next title change from a pane.
    mux_window:set_title(line)
  end),
}

-- ===========================================================================
-- GATHER AND SCATTER
--
-- A window shows one tab at a time; panes are the only side-by-side. These two
-- convert between the forms without restarting anything:
--
--   gather   pick another tab, its pane moves in here as a right split
--   scatter  pick a pane here, it leaves as its own tab
--
-- Gather has no Lua API, so it goes through the CLI -- and the CLI always
-- lands in THIS process: each wezterm-gui.exe puts its own socket in
-- WEZTERM_UNIX_SOCKET (wezterm-gui/src/main.rs:415), and a child it starts
-- inherits that. It has to: pane numbers are per process, so another
-- window's process has a "pane 3" too. Gather only ever offers this window's
-- tabs, so across windows there is nothing to gather -- by design, since
-- every window is its own process (see NEW WINDOW below).
--
-- If the move fails -- the tab closed while you picked, the socket is gone --
-- the reason shows in red in the tab bar. --no-auto-start: a lost socket
-- must not quietly start a background mux server instead.
-- On 20240203 `split-pane --move-pane-id` could kill panes; the nightly
-- fixed it (changelog, #6028).
-- ===========================================================================
-- LINUX 2026-10-30: /usr/bin from the .deb, with / and no .exe. On Windows
-- these were C:\Program Files\WezTerm and wezterm.exe.
local WEZTERM_DIR = wezterm.executable_dir or '/usr/bin'
local WEZTERM_EXE = WEZTERM_DIR .. '/wezterm'

-- The last line of a CLI's stderr: the error itself, without the log prefix.
-- A server-side refusal reads "... reason: "Error: pane_id 7 invalid" ...";
-- only the part in quotes is kept.
local function last_line(text)
  local line = tostring(text or ''):gsub('%s+$', ''):match('([^\r\n]*)$') or ''
  line = line:gsub('\27%[[%d;]*m', ''):gsub('^.-%s+ERROR%s+%S+%s+>%s+', '')
  line = line:match('reason: "(.-)"') or line
  line = line:gsub('^Error: ', '')
  return line ~= '' and line or 'no reason given'
end

local GATHER_TAB = wezterm.action_callback(function(window, pane)
  local here = pane:pane_id()
  local choices = {}
  for _, tab in ipairs(window:mux_window():tabs()) do
    local target = tab:active_pane()
    if target and target:pane_id() ~= here then
      local vars = target:get_user_vars() or {}
      local label = vars.wtagent or tab:get_title()
      table.insert(choices, {
        id = tostring(target:pane_id()),
        label = string.format('%s  [pane %d]', label, target:pane_id()),
      })
    end
  end
  if #choices == 0 then return end

  window:perform_action(wezterm.action.InputSelector {
    title = 'Gather into this tab',
    fuzzy = true,
    fuzzy_description = 'Tab: ',
    choices = choices,
    action = wezterm.action_callback(function(win, current, id)
      if not id then return end
      -- run_child_process waits for the CLI without holding up the window
      -- (it is async), so its verdict can be read.
      local ok, success, _, stderr = pcall(wezterm.run_child_process, {
        WEZTERM_EXE, 'cli', '--no-auto-start', 'split-pane', '--right',
        '--pane-id', tostring(current:pane_id()),
        '--move-pane-id', id,
      })
      if not ok then
        complain(win, 'Gather failed: ' .. last_line(success))
      elseif not success then
        complain(win, 'Gather failed: ' .. last_line(stderr))
      end
    end),
  }, pane)
end)

-- ===========================================================================
-- NEW WINDOW = NEW PROCESS
--
-- Every tab lives in the wezterm-gui.exe of its window. On 2026-09-29 Windows
-- ended one hung process and 10-15 agents died with it. So a new window is a
-- separate process: a hang costs that window's agents, no one else's.
-- Nothing ties the child to its parent -- no job object anywhere in the
-- nightly source -- so it outlives the window that opened it.
--
-- The price: windows can't trade panes (see GATHER), and each process has
-- its own wezterm.GLOBAL, so window names are per process.
--
-- wezterm-gui.exe from executable_dir: the build that is running opens the
-- next window, never another one.
-- ===========================================================================
local NEW_WINDOW = wezterm.action_callback(function(window, pane)
  local ok, err = pcall(wezterm.background_child_process, {
    WEZTERM_DIR .. '/wezterm-gui', 'start', '--always-new-process',
  })
  if not ok then
    complain(window, 'New window failed: ' .. last_line(err))
  end
end)

-- ALT+SHIFT+W: close this whole window. 2026-10-31, at Michael's word.
-- WezTerm has no close-window action (keyassignment index), so this is
-- QuitApplication: it ends this process, and each window is its own
-- process, so only this window goes. It asks first
-- (window_close_confirmation, default AlwaysPrompt; termwindow/mod.rs,
-- cab25161). If this process somehow holds more than one window, it refuses
-- rather than take the others down; Alt+F4 still closes just one.
local CLOSE_WINDOW = wezterm.action_callback(function(window, pane)
  local count = #wezterm.mux.all_windows()
  if count > 1 then
    complain(window, 'This process has ' .. count
      .. ' windows; ALT+SHIFT+W would close them all. Use Alt+F4.')
    return
  end
  window:perform_action(wezterm.action.QuitApplication, pane)
end)

-- A bare launch of wezterm-gui.exe (no arguments) would otherwise hand its
-- window to a running process. The pinned shortcuts already pass the flag.
-- Since 20220101.
config.default_gui_startup_args = { 'start', '--always-new-process' }

-- Closing a tab or pane always asks first. The default list (bash, sh, zsh,
-- ...) closes a plain shell silently. On Windows every pane ran WSL, which
-- isn't on that list, so it always asked. LINUX 2026-10-30, at Michael's
-- word: empty, so Linux asks every time too. Since 20210404.
config.skip_close_confirmation_for_processes_named = {}

-- ===========================================================================
-- KEYS -- ALT ("Option") is the house modifier.
--
-- The CTRL+SHIFT defaults still work; these are added, not swapped. Every
-- ALT+letter taken here stops reaching the shell and Claude Code as a Meta
-- key -- ALT+t, ALT+w, ALT+m, ALT+n, ALT+r are spent. ALT+b / ALT+f (word motion in
-- readline) are deliberately left alone.
-- ===========================================================================
local act = wezterm.action

config.keys = {
  -- Cursor-terminal habits ---------------------------------------------------
  -- Highlighting already copies: WezTerm's default mouse-up action is
  -- CompleteSelection(ClipboardAndPrimarySelection). Nothing to bind.
  { key = 'v', mods = 'CTRL', action = act.PasteFrom 'Clipboard' },

  -- SHIFT+ENTER = newline. Terminals send a plain CR for both Enter and
  -- SHIFT+Enter, so the app cannot tell them apart. This sends ESC+CR --
  -- the same sequence Claude Code's /terminal-setup writes for VS Code.
  { key = 'Enter', mods = 'SHIFT', action = act.SendString '\x1b\r' },

  -- CTRL+C: copy if text is selected, interrupt if not. Copying also clears
  -- the selection, so a second CTRL+C kills the process -- exactly Cursor.
  { key = 'c', mods = 'CTRL', action = wezterm.action_callback(function(window, pane)
      local sel = window:get_selection_text_for_pane(pane)
      if sel and sel ~= '' then
        window:perform_action(act.CopyTo 'ClipboardAndPrimarySelection', pane)
        window:perform_action(act.ClearSelection, pane)
      else
        window:perform_action(act.SendKey { key = 'c', mods = 'CTRL' }, pane)
      end
    end),
  },

  -- Tabs --------------------------------------------------------------------
  { key = 't', mods = 'ALT', action = act.SpawnTab 'CurrentPaneDomain' },
  { key = 'w', mods = 'ALT', action = act.CloseCurrentTab { confirm = true } },
  -- Cycle tabs. CTRL+TAB / CTRL+SHIFT+TAB work too -- WezTerm's own defaults.
  -- ALT+arrows is not available here; it belongs to panes, below.
  { key = ']', mods = 'ALT', action = act.ActivateTabRelative(1) },
  { key = '[', mods = 'ALT', action = act.ActivateTabRelative(-1) },

  -- Panes: split ------------------------------------------------------------
  -- Backslash splits side by side, minus splits stacked -- the keys look like
  -- the cut they make.
  { key = '\\', mods = 'ALT', action = act.SplitHorizontal { domain = 'CurrentPaneDomain' } },
  { key = '-', mods = 'ALT', action = act.SplitVertical { domain = 'CurrentPaneDomain' } },

  -- Panes: move between them. Arrows are the ones to remember; hjkl are there
  -- for the hands that already know them.
  { key = 'LeftArrow', mods = 'ALT', action = act.ActivatePaneDirection 'Left' },
  { key = 'RightArrow', mods = 'ALT', action = act.ActivatePaneDirection 'Right' },
  { key = 'UpArrow', mods = 'ALT', action = act.ActivatePaneDirection 'Up' },
  { key = 'DownArrow', mods = 'ALT', action = act.ActivatePaneDirection 'Down' },
  { key = 'h', mods = 'ALT', action = act.ActivatePaneDirection 'Left' },
  { key = 'j', mods = 'ALT', action = act.ActivatePaneDirection 'Down' },
  { key = 'k', mods = 'ALT', action = act.ActivatePaneDirection 'Up' },
  { key = 'l', mods = 'ALT', action = act.ActivatePaneDirection 'Right' },

  -- Panes: resize. No modal state to remember -- hold ALT+SHIFT and steer.
  { key = 'LeftArrow', mods = 'ALT|SHIFT', action = act.AdjustPaneSize { 'Left', 1 } },
  { key = 'RightArrow', mods = 'ALT|SHIFT', action = act.AdjustPaneSize { 'Right', 1 } },
  { key = 'UpArrow', mods = 'ALT|SHIFT', action = act.AdjustPaneSize { 'Up', 1 } },
  { key = 'DownArrow', mods = 'ALT|SHIFT', action = act.AdjustPaneSize { 'Down', 1 } },

  -- Panes: gather a tab in here, or scatter one back out --------------------
  { key = 'g', mods = 'ALT', action = GATHER_TAB },
  { key = 'g', mods = 'ALT|SHIFT', action = act.PaneSelect {
      alphabet = 'asdfghjkl', mode = 'MoveToNewTab' } },
  { key = 'G', mods = 'ALT|SHIFT', action = act.PaneSelect {
      alphabet = 'asdfghjkl', mode = 'MoveToNewTab' } },

  -- Panes: lifecycle ---------------------------------------------------------
  { key = 'z', mods = 'ALT', action = act.TogglePaneZoomState },
  { key = 'x', mods = 'ALT', action = act.CloseCurrentPane { confirm = true } },
  -- Overlays a letter on every pane; type it to jump there. The one that
  -- scales past four panes, when direction keys stop being obvious.
  { key = 'q', mods = 'ALT', action = act.PaneSelect { alphabet = 'asdfghjkl' } },

  -- Agents: same fuzzy roster, two destinations -----------------------------
  { key = 'a', mods = 'ALT', action = AGENT_IN_TAB },
  { key = 'a', mods = 'ALT|SHIFT', action = AGENT_IN_SPLIT },
  { key = 'A', mods = 'ALT|SHIFT', action = AGENT_IN_SPLIT },
  -- ALT+r: same roster, but Claude opens at its resume list. Free in Claude
  -- Code (its Meta keys are p, o, t, v); readline's revert-line is the loss.
  { key = 'r', mods = 'ALT', action = AGENT_RESUME_IN_TAB },

  -- Window ------------------------------------------------------------------
  -- Every new-window key opens a separate process (see NEW WINDOW), the
  -- CTRL+SHIFT+N and SUPER+N defaults included -- left alone they would
  -- still open windows inside this process.
  { key = 'n', mods = 'ALT', action = NEW_WINDOW },
  { key = 'n', mods = 'CTRL|SHIFT', action = NEW_WINDOW },
  { key = 'N', mods = 'CTRL|SHIFT', action = NEW_WINDOW },
  { key = 'N', mods = 'CTRL', action = NEW_WINDOW },
  { key = 'n', mods = 'SUPER', action = NEW_WINDOW },
  -- ALT+SHIFT+N: name this window, for the taskbar. See WINDOW TITLES.
  { key = 'n', mods = 'ALT|SHIFT', action = NAME_WINDOW },
  { key = 'N', mods = 'ALT|SHIFT', action = NAME_WINDOW },
  -- ALT+SHIFT+W: close this whole window (asks first). ALT+W closes a tab.
  { key = 'w', mods = 'ALT|SHIFT', action = CLOSE_WINDOW },
  { key = 'W', mods = 'ALT|SHIFT', action = CLOSE_WINDOW },
  -- ALT+M minimize. LINUX 2026-10-30: under X11 WezTerm's Hide is an empty
  -- function (window/src/os/x11/window.rs, cab25161), so GNOME does it:
  -- wm.keybindings minimize = Super+H, Alt+M. GNOME takes the key first;
  -- this line only matters on Windows.
  { key = 'm', mods = 'ALT', action = act.Hide },
}

-- ALT+1..9 jumps straight to a tab.
for i = 1, 9 do
  table.insert(config.keys, {
    key = tostring(i),
    mods = 'ALT',
    action = act.ActivateTab(i - 1),
  })
end

-- ===========================================================================
-- The active pane renders at the configured background, #1E1E1E. Inactive
-- panes are washed LIGHTER, not darker -- a grey filter over the ones you are
-- not in, the way a GUI greys out what is disabled.
--
-- Measured 2026-09-14 from a screenshot: dimming below 1.0 pushed inactive
-- panes to #141414, which read as the cleaner black and made the active pane
-- look murky by comparison. Multipliers above 1.0 lighten instead.
config.inactive_pane_hsb = { saturation = 0.7, brightness = 1.3 }

-- ===========================================================================
-- Mouse
-- ===========================================================================
config.mouse_bindings = {
  { event = { Down = { streak = 1, button = 'Right' } }, mods = 'NONE',
    action = wezterm.action.PasteFrom 'Clipboard' },
}

return config
