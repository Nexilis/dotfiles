# AGENTS.md

Repo-specific context for AI agents. General coding and commit conventions
come from the agent's own config; this file only records what is true about
this repo.

## Language: code is always English

Everything inside a code file is English, with no exceptions: identifiers,
comments, commit messages, and **every string the program prints** (prompts,
errors, progress, report headings). The owner is Polish and chats in Polish, which
is not a reason to emit Polish from a script; a message printed by code is part of
the code. Same rule holds in the private notes repo (`private-sync/AGENTS.md`).
Polish belongs in notes and in conversation, never in a `.sh`, `.go`, `.lua`,
`.fish`, `.nu`, or `justfile`.

## What this is

Personal dotfiles. Solo repo, no PR flow; commit directly to `master`.

**Tidy unpushed history before every push.** Rewrite `origin/master..HEAD`
so each commit is one topic and no commit undoes or redoes another: fold a
rename, fix-up or revert into the commit it corrects, and merge commits that
belong to one change (code plus its AGENTS.md note). Check that the final tree
is unchanged (`git diff <old-head> HEAD` is empty), and keep uncommitted local
changes out of it. Never rewrite what is already on `origin`. A backup branch
made for the rewrite is deleted, without asking, once the push succeeds; the
repo keeps only `master`.

- Real local path is `~/code/gh/prv/dotfiles`. Bootstrap scripts and the README
  are now self-locating / path-independent, so the clone can live anywhere.
- Primary machine is macOS. `bootstrap-macos.sh` covers it (Homebrew + optional
  Brewfile + linking); `bootstrap-fedora.sh` / `bootstrap-ubuntu.sh` cover Linux.

## Public repo: secrets hygiene

This repo is public. Do not commit secrets here, and be just as careful with
"semi-secrets": absolute paths that expose account or folder layout, internal
hostnames, and step-by-step notes on how local security is set up. None of that
belongs in a public file. When something is useful but too revealing, keep it
local-only (gitignored, like `.tickets/`) or in `tk`, and leave only a short
pointer here. See "Work secrets" for an example of that split.

## Layout

- `config/<app>/` mirrors `~/.config/<app>/` (kitty, nushell, fish, nvim, helix,
  yazi, ghostty, alacritty, and more). `config/fish` is kept as reference only;
  fish is not installed.
- `home/` holds files that live in `~`.
- `bootstrap/` holds provisioning scripts. `bootstrap-macos.sh`,
  `bootstrap-fedora.sh`, and `bootstrap-ubuntu.sh` are the entry points (all
  self-locating); `_config.sh`/`_link.sh` deploy configs; `*.bin.sh` install
  individual tools (Linux). macOS package installs are group-based, see below.
- `.tickets/` holds `tk` tickets.

## macOS packages: manifest + groups

`bootstrap-macos.sh` runs four steps in this order: stage 0 (Homebrew,
`brew trust` for the taps, `just`), then `_link.sh`, then `macos/defaults.sh`
(system settings via `defaults write`; also `just defaults`), then the package
groups via `bootstrap/justfile`. What gets installed is NOT decided in the script.

**Configs are linked BEFORE packages, deliberately.** Package installs are the
long, noisy, interruptible part. When that half is cancelled or dies, the shell,
editor and terminal config are already in place and the machine is usable. Do not
move `_link.sh` back to the end.

- **`bootstrap/macos-packages.txt`** is the manifest and the source of truth.
  Columns are `group  kind  package  [# note]`, whitespace-separated; `kind` is
  `formula`, `cask`, or `script` (the last one runs `bootstrap/macos/<pkg>.sh`,
  which is how the non-brew installers rustup / gocryptfs / drawdb are
  wired in). Scripts run after the group's casks, so `default-apps` (duti:
  ImageGlass for images, PdfCraft for PDF, GridCraft and WordCraft for office
  files) can rely on the apps being present. Each
  app must be launched once before duti has any effect; the script does that.
  macOS 26 then asks for confirmation per handler change; approve the dialogs.
  ImageGlass itself comes from the GitHub dmg via `imageglass` (script): no cask
  yet, and it is the only viewer of the three tried that passes Gatekeeper on
  macOS 26 (qView and nomacs failed, PicView crashed; see the manifest's
  Rejected list). Only leaves belong here, never Homebrew dependencies. The rejected
  and parked packages are listed at the bottom with reasons, so the "do not
  reinstall this" knowledge sits next to the list.
- **`bootstrap/macos/install-group.sh`** installs by group: `--list`, `--all`,
  `--interactive`, `--dry-run`. A failed batch is retried per package so the log
  names the one that broke, and no failure aborts the rest of the run.
- **`bootstrap/justfile`** exposes one recipe per group plus `pick`, `all`,
  `groups`, `link`, `loop-export`, `loop-import`. A bare `just` in
  `bootstrap/` lists everything, which is the point: nothing has to be
  remembered on a fresh Mac.
- The **`work`** group (macfuse + gocryptfs, keeper, slumber,
  googleworkspace-cli, azure-cli, git-credential-manager (see Repo notes), and colima + docker + docker-compose for the
  CubeJs local stack; Colima replaces Docker Desktop; `nvim-copilot`, which
  creates `~/.local/share/nvim/copilot`, the marker without which Neovim does
  not load copilot.lua; Linux never gets it) defaults to **no** in
  `--interactive`; the private Mac runs without it. Hammerspoon is NOT in it: it
  lives in `desktop` and belongs on both machines.
- The **`claude`** group (`just claude`) sets up Claude Code on both Macs; see
  the Claude Code section.
- **drawDB** (database diagram editor) is a `script` row in the `dbs` group (with the dbx
  database client), which runs after `langs` because the build needs node and Rust from there:
  `macos/drawdb.sh` clones a pinned release tag into `~/.local/share/drawdb`,
  checks the tag's commit, applies `macos/drawdb-hash-router.patch`, builds it
  and packs `dist/` with Pake (pinned `PAKE_VERSION`) into
  `/Applications/drawDB.app`; Pake needs Rust, so `rustup` runs first. Pake
  serves local files without a history-mode fallback, so the patch switches
  drawDB to hash routing. To bump drawDB, change `VERSION` and `EXPECTED` to a
  release at least 7 days old and check the patch still applies and that no new
  `window.open("/...")` path appeared. To bump Pake, move `PAKE_VERSION` and
  `PAKE_BEFORE` together.

- **nc.app, yazi.app, btop.app** come from one `script` row in the `apps`
  group (after `cli-core` and `files`, which install btop and yazi):
  `macos/tui-apps.sh [name...]` copies `/Applications/Ghostty.app` once per
  program with its own bundle id (`local.dotfiles.<name>`) and an ad-hoc
  signature. The main executable is a small C launcher (macOS launch
  constraints kill a shell script there) that starts the copied Ghostty with
  `command = direct:nu --login --commands <program>` and a coloured Dock icon.
  The nu login shell is what gives the program Homebrew's PATH and EDITOR; a
  Dock launch has only the launchd PATH. An `APPS` entry is
  `program|colors|app name`; the app name defaults to the program. nchat ships
  as **nc** (bundle, id and executable all `nc`, launcher still runs the real
  nchat): the company security agent flagged a bundle named nchat as a
  disallowed app, so the name is decoupled from the program. The copies read
  the same `~/.config/ghostty` config and never update themselves: rerun the
  script after a Ghostty update. It skips an app that is running.

**Consent rules for `--interactive` (learned the hard way).** The first real run
installed groups nobody approved. Two causes, both fixed, neither to be undone:

- Answers are read from **`/dev/tty`**, never from stdin. `just` runs the recipe
  through a shell, so stdin is whatever the caller left behind; reading it made
  every prompt return instantly and the whole list flew past unanswered.
- There is **no fallback to defaults**. The old code printed "taking the
  defaults" on end of input, which answered YES for 11 of 12 groups on nobody's
  behalf, `work` (macfuse, a kernel extension) included once answers shifted by
  one. No terminal is now a hard error, exit 3. Installing unapproved software is
  worse than doing nothing.
- The chosen groups are restated and confirmed once more before the first install.
- The confirmed groups are saved per machine in
  `~/.local/state/dotfiles/macos-groups` (`$XDG_STATE_HOME` if set; not with
  `--dry-run`). The next `just pick` offers to reuse them; answering no asks per
  group again, with each default taken from the saved choice (a group missing
  from it defaults to no, so a group new in the manifest is never installed
  unasked). Delete the file to get the original defaults back.

Gotcha: do not name a bash array `GROUPS`. It is a bash special variable holding
the user's unix group IDs, and assigning to it silently gives you group numbers
instead of your values. `install-group.sh` uses `SELECTED`.

Gotcha: macOS ships bash 3.2, where `"${arr[@]}"` on an empty array trips
`set -u`. Empty-array expansions need the `${arr[@]+"${arr[@]}"}` guard.

The private-side counterpart is `private-sync/tech/apple-macbook.md`: the four
commands to start a fresh Mac, the manual steps no script can do (Privacy &
Security permissions per app, `.git` in the Syncthing `.stignore`, FileVault,
macFUSE reduced security), and the parked software list.

## Claude Code

The `claude` group installs and configures everything, in this order: `rtk`,
`vale` and `lightpanda` (brew; lightpanda is the headless browser the agent
fetches web pages with), `claude-code.sh` (native installer, which updates
itself; the Homebrew casks do not), `claude-sync-links.sh`, `claudette-vale.sh`, then
`claude-plugins.sh` and `claude-powerline.sh`. Every step is a no-op on a
configured Mac.

- **Config lives in the synced Claude folder** (`~/Documents/sync/.claude`,
  Syncthing), never in this public repo: settings.json carries company skill
  names and permission rules. `claude-sync-links.sh` symlinks CLAUDE.md, the
  claudette/codette files, RTK.md, settings.json, vale, agents, commands and
  mods into `~/.claude`. A real file in the way is moved to
  `<name>.bak.<timestamp>` and replaced by the link, so the synced config always
  wins. It used to skip them, and a fresh Mac kept a stub CLAUDE.md, RTK.md and
  settings.json left by an earlier `rtk init -g`, so none of the synced config
  loaded. The Claude files here are `home/.claude/themes` and the statusline in
  `config/claude-powerline`.
- **Herdr.app and hc** (`ai-agents` group): Claude Code runs in Herdr.app
  (cask `herdr-app`, updates itself), and delegated work runs as hc helpers.
  `herdr-core.sh` installs hc into `~/.local/bin` at a pinned `HC_VERSION`;
  raise it only to a release at least 7 days old, after that `hc update`
  works. The helper templates live in the synced Claude folder under
  `hc-templates`; `claude-sync-links.sh` links them to
  `~/.config/herdr-core/templates`. New Herdr terminals start nu, as Ghostty
  does: `shell` in `herdr-core/config.toml`, which `_link.sh` links as a single
  file (the folder also holds the templates link). Helpers are unaffected: hc
  runs a template's command through `sh -c`. The herdr TUI (formula `herdr`)
  is not installed: Herdr.app replaced it.
- **A symlinked settings.json survives Claude Code's own writes** (tested
  2026-10-14 with `claude plugin disable`/`enable`: the link stayed and the
  synced file changed).
- **Per machine, deliberately not synced:** settings.local.json, and
  `plugins/installed_plugins.json` / `known_marketplaces.json`, which hold
  absolute cache paths and install times. `claude-plugins.sh` installs every
  plugin `enabledPlugins` lists instead.
- **Mods** (plugins that change the terminal view) live in the synced
  `mods/` folder, registered in settings.json as the `local-mods` directory
  marketplace. It holds `tool-lines` (each tool call as one clickable line,
  `/tool-lines [on|off]`), a copy of a colleague's mod from a private company
  repo, which is why it is not in this public repo. The copy does not follow
  upstream; re-copy to update. The marketplace path in settings.json is
  `~/.claude/mods` (Claude Code expands `~`; tested 2026-10-18), because the
  Macs have different usernames. Do not run `claude plugin marketplace add` on
  it: that rewrites the synced path to this Mac's absolute one.
- `~/.claude` is also a local git repo (no remote) used for snapshots before
  config moves.
- **Statusline: claude-powerline**, a global npm package pinned in
  `claude-powerline.sh` (bump `VERSION` only to a release at least 7 days old).
  settings.json runs `~/.config/claude-powerline/statusline.sh`, which calls
  powerline and swaps the 5-hour and 7-day reset countdowns for clock times
  (`14:53`, `Fri 14:53`); powerline has no option for that. The wrapper matches
  powerline's countdown format (`2h 10m`, `3d 5h`), so a release that changes
  it makes the countdowns show again; nothing else breaks. The 5-hour and 7-day
  segments only appear when Claude Code sends `rate_limits` (subscription
  plans). It replaced a private custom statusline, removed 2026-10-14.
- **Sub-agent count** (`⚙ agents: N`): the statusline input has no field for
  running sub-agents, so `config/claude-powerline/subagents.sh` keeps one
  marker per sub-agent in `~/.cache/claude-subagents/<session>`, wired as
  SubagentStart / SubagentStop / SessionEnd hooks in the synced settings.json.
  `statusline.sh` counts them into `CLAUDE_SUBAGENTS` for powerline's `env`
  segment and skips markers older than 2 hours (a killed sub-agent may never
  fire SubagentStop). `refreshInterval: 5` keeps the count fresh while the main
  session is idle.
- **The footer row under the statusline cannot be hidden.** It carries the
  permission mode ("auto mode on") and background task count; the settings
  reference (checked 2026-10-14) only offers `hideVimModeIndicator` and
  `prStatusFooterEnabled`.

## Deploy mechanism (symlinks)

Configs are deployed as symlinks into this repo, so editing a live file edits
the repo file and changes are tracked directly. `bootstrap/_link.sh` does the
linking (cross-platform, self-locating, idempotent): `config/* -> ~/.config/*`
and `home/* -> ~/`. It is safe to rerun. It skips any target whose content
differs from the repo unless `--force`, and backs up anything it replaces to
`<target>.bak.<timestamp>`. Use `--dry-run` to preview. `_config.sh` now just
delegates to `_link.sh` (it no longer does `rm -rf` + `cp -r`).

Where the live folder also holds state or secrets, only single files are
linked: `omp/`, `nchat/`, `herdr-core/`, `herdr-app/` (settings and key
bindings) and `gh/` (`config.yml`; `hosts.yml` holds the token). The map with
reasons is the header of `_link.sh`. `gh config set` keeps the link (tested
2026-12-05); Herdr.app's own writes are not tested yet, so rerun
`_link.sh --dry-run` after changing Herdr settings in the app.

Migration tracked in `tk` ticket `dot-4u09`. All `config/*` and `home/*`
entries are now symlinked (no skips). App-generated state inside symlinked
dirs is kept out of git via `.gitignore`. Per-dir reconcile details live in
`tk show dot-4u09`.

## Tickets

Tasks are tracked with the `tk` CLI; tickets are markdown in `.tickets/`.
`tk list`, `tk show <id>`, `tk add-note <id> "..."`, `tk status <id> <state>`.
Keep full task state in the ticket and reference it here, do not duplicate it.

`.tickets/` is local-only: gitignored and not committed (the repo is public).
The files live on disk so `tk` works; they are just never tracked.

## Tools

- `config/kitty/tools/contrast/` is a Go module that reports WCAG contrast of a
  kitty theme against its background. Run `just check-all` from that dir.
- `config/kitty/tools/colorpick/` is a Go module that reports the most common
  colors inside a rectangular region of a PNG. Use it to ground-truth which
  palette color an app paints in a screenshot before changing a theme, instead
  of guessing. `just pick <image> <x> <y> <w> <h> [topN]`.

## Ghostty

Ghostty is the terminal (cask `ghostty`, group `shell`). kitty is no longer
installed; `config/kitty/` stays only as reference and for its `tools/`.

- The config file is `config/ghostty/config.ghostty`, the name Ghostty 1.4
  documents. `_link.sh` links the whole dir like every other `config/*`.
- Dark is `theme = Smyck`. Hyper+T (Hammerspoon) runs
  `config/ghostty/toggle-theme.sh`, which creates or deletes the gitignored
  `theme-override` (light: Modus Operandi) and reloads Ghostty over AppleScript.
  Ghostty has no theme-toggle action of its own.
- `macos-option-as-alt = left`: left Option is Alt for nchat and nushell
  shortcuts; right Option types Polish letters (Polish Pro layout).
- `keybind = cmd+z=text:\x1f`: cmd+z never reaches the program, because
  Ghostty binds it to its own undo (reopen a closed tab or split). The binding
  sends ctrl+_ instead, so cmd+z is undo in every program that undoes on that
  byte. Claude Code does by default (`chat:undo`). nushell reads the byte as
  ctrl+7 and binds it in `config.nu`; nvim binds `<c-_>` in insert mode, next
  to the `<D-z>` that Neovide sends. A new terminal program needs the same
  mapping. Ghostty's undo stays on cmd+shift+t.
- On macOS Ghostty starts the shell through `/usr/bin/login`, which prints
  "Last login" and "You have mail". The empty `home/.hushlogin` turns both off.

## Shell: nushell

nushell is the interactive shell, in Ghostty only.

- The login shell is the system zsh. Ghostty starts nushell with
  `command = /opt/homebrew/bin/nu`; the path is absolute because an app
  launched from the Dock does not have Homebrew on PATH.
- The environment (PATH, EDITOR, LG_CONFIG_FILE, FZF_*, LUA_*) lives only in
  `home/.zprofile`, POSIX sh. Neovide starts nvim through `/usr/bin/login` and
  the login shell, so a nu-only environment would leave nvim without it.
  `config.nu` imports the same file at startup with `zsh -lc 'env -0'` (about
  60 ms). nu as the login shell was rejected: tools that hand `$SHELL -c` a
  POSIX command line (nvim `system()`, plugins, fzf previews) break on `&&`,
  `$(...)` and `2>/dev/null`, which fish accepted.
- The only tracked nushell file is `config/nushell/config.nu`. On macOS nushell's config
  dir is `~/Library/Application Support/nushell`, which also holds history and
  data, so `_link.sh` links the single file there. On Linux `~/.config/nushell`
  is the whole-dir link, and `.gitignore` keeps everything but `config.nu` out.
- `config.nu` generates the carapace, starship, zoxide, and fzf init files into
  the user autoload dir when they are missing. carapace is the external
  completer: argument completion for git, brew, docker and others, which fish
  had built in. Autoload runs after `config.nu`, so they
  load in the same session. `u` deletes them after upgrades so they regenerate
  for the new versions.
- Secrets live in `autoload/secrets.nu` (mode 600, untracked). A one-off
  migration script wrote it once from the exported fish universal variables.
- History is SQLite (`history.sqlite3` in the config dir, mode 600), so each
  entry keeps its directory and exit status. Inline hints come from history.
  On 2026-11-09 the work Mac's fish history was imported with `history import`,
  minus lines in fish-only syntax (`&&`, `||`, `set`, `function`). The same
  migration script that wrote `secrets.nu` does this import on the private Mac.
- `config/fish` stays as reference; fish is uninstalled.
- nvim terminals start nu explicitly (`:terminal nu`, toggleterm
  `shell = "nu"`). `vim.o.shell` stays at its default so `:!` keeps working.

## nchat

Terminal client for Telegram and WhatsApp (`apps` group, from the author's tap
`d99kris/nchat`). `~/.config/nchat` also holds the account sessions
(`profiles/`) and the message cache (`history/`), so `_link.sh` links only
`ui.conf`, `key.conf` and `color.conf` from `nchat/`; `app.conf` stays local
because it holds proxy credentials. nchat writes its config files through the
links, in sorted key order, so changes made in the app show up in git. It reads
them only at start. `ui.conf` sends audio attachments to mpv in the terminal
and everything else to `open`, and turns on desktop notifications. Its
`desktop_notify_command` shows only the sender or group (`%1`), never the
message text (`%2`), which nchat's default `osascript` command includes. Quit
nchat before editing `ui.conf`: it saves its settings at exit. WhatsApp goes through whatsmeow, an unofficial
library, which WhatsApp's terms do not allow.

## Neovide

Neovide comes from the `neovide-app` **cask** (homebrew-cask), not the
homebrew-core `neovide` **formula**. The formula is a CLI-only bottle that leaves
`Neovide.app` buried in the Cellar (never in `/Applications`); the cask installs
the signed app to `/Applications` and links the `neovide` binary onto PATH, so we
get both. Set in `macos-packages.txt`, group `editors`.

`config/neovide/config.toml` turns off `startup-message-capture`. As of 0.17.2
Neovide captures startup messages through a temporary `ext_messages` UI, and
noice.nvim refuses to start while a UI advertises `ext_messages` ("You're using
a GUI that uses ext_messages"). Reference:
https://neovide.dev/command-line-reference.html#startup-message-capture

**Do not reintroduce a custom Dock icon.** We used to ship an inset-squircle
`.icns` and apply it as a macOS custom icon (FinderInfo xattr + Icon resource),
because the stock upstream icon is a full-bleed cog that looks oversized and
plate-less next to native apps. It was removed: the icon reverts to stock on
launch anyway, and Neovide runs almost all day here, so the machinery cost more
than it delivered. Gone with it: `bootstrap/macos/neovide-app.sh`, the vendored
`.icns` and PNG, the `neovide-icon` just recipe, the manifest `script` row, and
the reapply hook that used to live in the `u` shell function.

## Karabiner-Elements

`config/karabiner/karabiner.json` does three things: `caps_lock` -> Hyper, a
right `cmd`/`option` swap globally, and a left `cmd`/`option` swap plus a device
ignore for specific external keyboards.

**`caps_lock` -> Hyper must stay global, on every keyboard.** It was briefly
scoped with a `device_if` condition (built-in keyboard plus one external), on the
assumption that Hyper only matters where Hammerspoon runs and that the private
Mac would go without Hammerspoon. Both halves were wrong: Hammerspoon is needed
on the private Mac as well (the virtual desktop shortcuts are not optional), and
scoping silently kills Hyper the moment a keyboard outside the list is attached,
which reads as "Hammerspoon did not load my config". Reverted; do not scope it
again.

**kanata was evaluated as a replacement and rejected.** On macOS it still needs
the Karabiner DriverKit VirtualHIDDevice driver, so it does not remove the
Karabiner dependency, and it only offers `macos-dev-names-include` /
`macos-dev-names-exclude` (which devices to grab). It cannot give *different
mappings per keyboard*, which this config depends on.

## BetterCmdTab

Replaces the macOS Cmd+Tab switcher. The reason it is here: the built-in one
skips minimized windows unless you hold `option` and release `cmd` before it,
and that trick cannot be automated from Karabiner. Karabiner emits modifiers
wrapped around the mapped key, so `option` would go up before `cmd` does, and
`to.sticky_modifier` does not document when it clears. The fix belongs in an app
that reopens the windows, not in a key remap.

`config/bettercmdtab/config.json` is tracked and symlinked by `_link.sh` like
any other `config/*` dir. This works because the app resolves symlinks before
its atomic write (`ConfigFile.swift`: `data.write(to: url.resolvingSymlinksInPath(),
options: .atomic)`), so the temp+rename replaces the repo file instead of eating
the link. The sync is two-way and live: edits to the file apply within a second,
GUI changes are written back after a 500 ms debounce plus a flush at quit. The
round trip is byte-stable, so no-op churn does not show up in `git status`.

**A fresh machine needs no import step.** The only thing that arms the sync is
the file existing: `armWatcher()` opens `config.json` and sets `watchingFile`,
with no preference gating it. So `_link.sh` running before the first launch is
enough, and the settings apply on their own. The Settings -> General -> Backup ->
Configuration file -> Create button only writes the file the first time, on a
machine that does not have it yet. The plist domain
`pro.bettercmdtab.BetterCmdTab` stays the primary store; the JSON is the synced
mirror of it.

Two things to know:

- **After moving or relinking the file, restart the app.** It watches an open
  file descriptor, so the live config keeps pointing at the old inode until the
  watcher re-arms; writes still land in the repo, reads do not.
- **Never track the plist domain instead.** `~/Library/Preferences/pro.bettercmdtab.BetterCmdTab.plist`
  is owned by `cfprefsd` (which rewrites it out from under a symlink) and it
  carries volatile state: an update-check timestamp and `Switcher.recentlyClosed`
  with app names and window titles. This repo is public.

`schema.json` sits next to the config, is generated from the running build, and
is gitignored; the app rewrites it when absent, so a fresh clone self-heals.

**The file does not carry the keybindings.** The 18 `BetterShortcuts_*` keys exist
only in the plist domain. The Settings export is no way around it: it takes the
same key set as the config file, which upstream's config reference states
outright. So `config.json` covers preferences, `appExceptions`,
`scopedShortcutList` and `shortcutOverrides`, and every actual key assignment
falls back to the app default on a fresh machine. Nothing is lost while the
bindings are the defaults, which is the case today. Tracked in `tk dot-v0b2`.

**`Switcher.disabledSymbolicHotKeys` is crash bookkeeping, not config; leave it
out.** The app takes cmd+Tab, cmd+shift+Tab and cmd+` from the WindowServer at
runtime through the private `CGSSetSymbolicHotKeyEnabled`, so nothing lands in
`com.apple.symbolichotkeys` and an empty check there proves nothing. That key is
just the record of what to re-enable, and copying it between machines would only
describe a state some other machine was in.

**If cmd+Tab does nothing at all, relaunch BetterCmdTab.** The WindowServer
disable outlives the process, and a SIGKILL or a crash skips the restore path, so
the native switcher stays dead system-wide. The next launch clears it
unconditionally (`SwitcherController.start()` self-heals; see
`SymbolicHotkeyGuard.swift`), and a reboot works too.

## Loop

Window manager: hold the trigger key and pick a direction, or use the radial
menu. It took over the window moves Hammerspoon used to do; Hammerspoon keeps
only `Hyper+o` and `Hyper+p`.

Settings live in the `com.MrKai77.Loop` defaults domain. `cfprefsd` owns that
plist, so it is tracked as a copy, not a symlink: `bootstrap/macos/loop.plist`,
moved by `bootstrap/macos/loop.sh`.

`keybinds` is empty on purpose: the owner keeps no shortcuts from third-party
apps he does not use, so Loop is driven by the trigger key and the radial menu
only. Do not restore the default keybinds.

The last entry of `radialMenuActions` is the centre action; the rest share the
ring. Within 10 pt of the start point nothing is selected, so the very centre of
the menu is dead by design (hardcoded `noActionDistance` in
`MouseInteractionObserver.swift`, upstream declined a change in
https://github.com/mrkai77/Loop/issues/1149). Esc closes the menu without acting.

- **After changing settings in the app, run `just loop-export` in `bootstrap/`**
  and commit `loop.plist`. Nothing writes it back on its own.
- The export drops per-machine keys: `timesLooped`, `lastUsedAccentColor1/2` and
  every `*__DEFAULTS__synchronizeTimestamp`. It is stable, so a repeated export
  with no setting change leaves `git status` clean.
- The `desktop` group's `loop` script imports only when the domain has no
  `keybinds` yet, so a rerun never overwrites local changes. `just loop-import`
  forces it. Import quits Loop first, because Loop writes its in-memory settings
  back at quit.

## Hammerspoon

Installed on every machine, private included: it carries the virtual desktop
switching shortcuts, which are daily-use. It sits in the `desktop` package group,
not `work`.

**Diagnosing "Hammerspoon did not load my config".** Check whether the `iss`
process is running: `pgrep -fl hammerspoon/iss/iss`. Only `init.lua` starts it,
so a live `iss` proves the config loaded and the problem is downstream, almost
always the `Hyper` modifier not arriving (see Karabiner) or Secure Event Input.
Reloading is awkward by design: the AppleScript/IPC bridges are off and
`init.lua` hides the default menubar icon, so there is no tool-driven reload;
quit and relaunch the app.

Config is `config/hammerspoon/init.lua`, linked to `~/.config/hammerspoon`.
Hammerspoon only finds it there because `macos/defaults.sh` sets the
`MJConfigFile` default; without it the console says "Can't find
~/.hammerspoon/init.lua". `Hyper` = `cmd+ctrl+alt+shift`.
Keybindings:

- `Hyper+p`: move the focused window to the next screen, keeping its relative
  frame.
- `Hyper+o`: tile standard windows on the focused screen. 1 window maximizes;
  2 windows cycle 50/50 -> 30/70 -> 70/30 (a repeat at 50/50 swaps sides);
  3+ windows use main+stack (one big left, the rest stacked right) and each
  repeat rotates which window is main. Moves are instant:
  `hs.window.animationDuration = 0`.
- `Hyper+Tab`: MRU application switcher (`hs.chooser`). App-level on purpose; the
  code comment explains why window-level froze (HS #3712 all-windows AX stall).
- `iss` (`Hyper+arrow`): instant Space switch. Vendored C source from
  github.com/joshuarli/iss, built and launched from `init.lua`. Upstream has
  no keyboard trigger; the Hyper+Left/Right block in `cb()`, the keyDown bit
  in the tap mask, and the `can_switch` edge check on the macOS 27 path in
  `post_switch()` (stops the black bounce past the first/last Space) are ours,
  so re-add them when re-syncing from upstream.
  macOS 27 ignores synthetic dock swipes without a raw IOHID payload (CGEvent
  field 4205); upstream 09beeb6 added it, and an older copy silently stops
  switching after an OS update. `init.lua` runs `make` on every load, so a
  Hammerspoon relaunch picks up a changed `iss.c`.
- Every Space change (Hyper+arrow, trackpad swipe, Mission Control) shows a
  short "Desktop N" alert on that screen; the same `hs.spaces.watcher`
  updates the menubar number icon. Reading Spaces still works;
  only moving windows between them is dead (see below).
- Menubar Kill/Run Zscaler items appear only when `/Applications/Zscaler`
  exists, so the private Mac does not show them. They run `~/kill-zscaler.sh`
  and `~/run-zscaler.sh`, which live only on the work Mac, outside this repo.
- Menubar keep-awake has two sources. The manual Caffeinate toggle holds screen
  and system awake and turns off on battery. The Agent keep-awake is always on:
  it holds only the system awake (`systemIdle`) while any Claude Code or omp
  turn runs, battery included, and the menu shows how many sessions are working.
  The omp side is `omp/extensions/keep-awake.ts` (see the omp section). Lid close
  still sleeps. `claude-busy.sh` keeps one marker per working session in
  `~/.cache/claude-busy`; it is wired as Claude Code hooks in
  `~/.claude/settings.json`, which comes from the synced Claude folder (see the
  Claude Code section): `UserPromptSubmit` and `PostToolUse` run `claude-busy.sh busy`;
  `Stop`, `StopFailure` (fires on Esc and API errors, `Stop` does not) and
  `SessionEnd` run `claude-busy.sh idle`. Command:
  `"$HOME/.config/hammerspoon/claude-busy.sh" busy`, timeout 5. Hammerspoon
  drops markers older than 2 h and all of them when no `claude` or `omp`
  process runs. Testing from a Claude Code shell: macOS `pgrep` skips its own
  ancestors, so `pgrep -x claude` finds nothing there; add `-a`.
  Claude Code itself also spawns `caffeinate -i -t 300` during a turn (seen on
  2026-09-27, not in its docs). The hooks stay: they are the documented path
  and feed the menu status.

Gotchas:

- **Reload**: the AppleScript/IPC bridges are off, so a tool can't reload it.
  Reload from the menubar space-number icon -> Reload.
- **Secure Event Input** blocks all CGEventTaps, which kills `iss` (Hyper+arrow)
  and Hyper+Tab. Apps sometimes leak it on a dead pid. The menubar surfaces the
  current holder; reboot clears a stuck one.

**Dead end - "move focused window to space N" is not possible cleanly.** We tried
`Hyper+1..9` -> `hs.spaces.moveWindowToSpace`. Apple disabled the private Spaces
API in macOS 15 Sequoia and it is still gone in macOS 26 Tahoe: the call returns
`true` but no-ops (so an alert "succeeds" while the window never moves). Upstream:
Hammerspoon issues #3636 and #3698. The only userspace workaround is a visible
hack: synthesize a mouse-down on the titlebar, fire the native Mission Control
space-switch shortcut so the held window is dragged along, then release. It
always follows the window (no move-only), rides the ~0.5-0.7s animated switch and
moves the cursor, needs native MC shortcuts enabled, and Electron/atypical-titlebar
apps (Slack) need an extra 1px drag step. Clean, invisible moves need the
SIP-disabled route (yabai), which `iss` exists to avoid. Decided not worth it;
drag windows by hand. A short pointer sits where the binding would go in
`init.lua`.

## App theming notes

- The kitty `*.auto.conf` palette tunes the ANSI colors to read as *foreground*
  text on the background (AA). TUIs that paint an ANSI color as a *background*
  (lazygit selected line, yazi tabs) then get dark default text on a dark-ish
  blue, which fails contrast. A single ANSI slot can't be both, so those are
  fixed per-app, not in the kitty palette:
  - `config/lazygit/config.yml`: `selectedLineBgColor: [reverse]` (reverse is
    theme-agnostic; readable in both light and dark kitty).
  - `config/yazi/theme.toml`: `[tabs]`, `[mode]`, and `[which]` (the which-key
    prefix popup) use fixed hex fg+bg with their own background, so they read
    regardless of the kitty background.
- lazygit on macOS reads `~/Library/Application Support/lazygit`, not
  `~/.config`. To keep it inside the symlink migration, `config/nushell/config.nu`
  sets `LG_CONFIG_FILE=$HOME/.config/lazygit/config.yml`, so lazygit loads the
  repo-symlinked config. State (`state.yml`) still lives in Application Support.
- Claude Code's own theme colors (the dark user-message chip, the amber "auto
  mode on" hint, dim secondary text) are NOT from the kitty palette. They are
  overridable only through a custom theme, so `home/.claude/themes/` ships two:
  `cvlight.json` (base `light`) and `cvdark.json` (base `dark`), each overriding
  `userMessageBackground`, `autoAccept`, and `inactive`. `_link.sh` links the
  dir to `~/.claude/themes` (a nested link; the rest of `~/.claude` is state and
  must not be symlinked, so `.claude` is listed in `NESTED_ONLY` and skipped by
  the wholesale `home/*` pass). Claude Code hot-reloads that dir.
  - Trade-off: a custom theme pins one base, so it does NOT follow the OS
    light/dark like the default `auto`. Switch manually with `/theme` (pick
    "CV Light" or "CV Dark") when you flip appearance. The active selection is
    stored by Claude Code in an undocumented spot, so it is not committed here.
  - `userMessageBackground` only shows in fullscreen rendering mode (`/tui
    fullscreen`); inline mode has no message chip.
  - Gotcha: a brand-new theme file needs a Claude Code restart to appear in
    `/theme` the first time (the watcher only catches changes to a dir it
    already scanned at startup). Later edits to an existing file hot-reload.

## Neovim terminal mode

Terminal-mode keymaps live in `config/nvim/lua/init.lua` (`set_terminal_keymaps`,
run from a `term://*` TermOpen autocmd). ESC and `<C-[>` are deliberately NOT
mapped there: TUIs running inside the terminal (e.g. omp) need ESC themselves.

**Gotcha (hard-won):** under Neovide, ESC and `<C-[>` arrive as the *same* key, so
any `<C-[>` terminal map also swallows ESC. You cannot have both "ESC reaches the
TUI" and "Ctrl+[ leaves terminal mode" in Neovide; they are one keystroke. Leave
terminal mode with `<C-w>w` (jump to next window) or the built-in `<C-\><C-n>`. Do
not re-add an `<esc>`, `<C-[>`, or `jk` terminal-mode exit unless you want ESC
captured again (which breaks TUIs like omp).

## omp (oh-my-pi AI coding agent)

Current AI-agent tryout (replaced maki and pi). Installed from `can1357/tap`
via `bootstrap-macos.sh`; `omp/config.yml` and `omp/models.yml` are linked into
`~/.omp/agent/` by `_link.sh` (only these files; the dir also holds the auth
store and sessions), and so is `omp/extensions/keep-awake.ts`, which is
auto-discovered from `~/.omp/agent/extensions/`. It writes the Hammerspoon
keep-awake marker (`omp-<sessionId>`) on `agent_start` and `tool_result`, and
removes it on `agent_end` (fires on abort and error too; skipped while
`willContinue` says an auto-retry follows) and `session_shutdown`. Subagents
(`ctx.agent.kind === "sub"`) are ignored. omp does not run the Claude Code
hooks in `~/.claude/settings.json`. Model auth is `OPENROUTER_API_KEY`, set in the local,
untracked `secrets.nu` in nushell's user autoload dir (see "Shell: nushell"). `models.yml` pins the OpenRouter upstream provider for
glm-5.2 to Novita (`openRouterRouting.only`); may move to an OpenRouter-side
preset later.

Gotchas learned the hard way:

- **web_search is broken in published builds** (baked CI `__dirname` for the
  `header-generator` package). Local workaround: the package is copied under
  `/Users/runner/work/oh-my-pi/oh-my-pi/node_modules/`. Cleanup tracked in
  `tk dot-l6vh`; once upstream fixes bundling, remove `/Users/runner`.
- **omp discovery inherits Claude Code config**, including plugin MCP servers
  from `~/.claude/plugins/cache/` — and it ignores Claude's `enabledPlugins`
  disable flag. To turn a discovered server off, add its **plugin-qualified**
  name (`<plugin>:<server>`) to `disabledServers` in `~/.omp/agent/mcp.json`;
  the bare server name does not match.

## Work secrets

Work secrets use a gocryptfs vault, mounted on demand via the `dec` / `unmount`
aliases in `config/nushell/config.nu`. Install steps are in `bootstrap-macos.sh`.
Setup details and the rationale for the tooling choice are kept local-only in
`tk dot-0te4`, not in this public repo.

## Repo notes

- `config/nvim/lazy-lock.json` shows up untracked; it is noise, do not commit it.
- **`home/.gitconfig`: section order is load-bearing, do not "tidy" it.** The
  generic `[credential]` block MUST stay above the per-URL ones. Each block
  starts with an empty `helper =`, which resets the accumulated helper list, and
  git applies the blocks in file order. With the generic block last, its reset
  wipes the GitHub-specific `gh auth git-credential` and leaves
  git-credential-manager (the Azure DevOps one) handling github.com. Verified
  with `git credential fill` against both orderings: generic-first invokes the
  gh helper, generic-last invokes gcm. The GCM installer rewrites the file into
  the wrong order: its pkg `postinstall` runs `git-credential-manager configure`,
  so every install or upgrade does it. `bootstrap/macos/gitconfig-restore.sh`
  checks out the repo version when the file differs only by line order; the
  `work` group runs it after the GCM cask and the `u` function in `config/nushell/config.nu` after
  `brew upgrade`. GCM lives in `work` because only Azure DevOps needs it; on a
  Mac without it, non-GitHub HTTPS hosts print one "No such file" line and fall
  back to the normal prompt.
