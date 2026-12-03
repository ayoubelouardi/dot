# dot

Personal dotfiles for Debian + Sway (ThinkPad-oriented). Configs live in this
repo and are symlinked into `$HOME` / `$HOME/.config`, so edits here take effect
immediately on the running setup.

## Layout

| Path | What it is |
| --- | --- |
| `.bashrc`, `.bash_aliases`, `.profile`, `.inputrc`, `.vimrc`, `.tmux.conf` | shell / editor config |
| `sway/` | Sway config, status bar script, key-handling scripts, systemd units, `bin/` helpers |
| `kitty/`, `ghostty/`, `zellij/`, `rofi/`, `swaync/`, `fastfetch/`, `htop/`, `ollama/` | application configs |
| `script/install.sh` | link all dotfiles into `$HOME` (backs up anything it replaces) |
| `script/install-single.sh <app>` | link one config directory only |
| `script/update.sh` | apt/snap/npm system update (run via `yupdate`) |
| `script/fanctrl.sh` | ThinkPad fan level control (CLI + zenity GUI) |
| `script/bootstrap-bare-metal.sh` | minimal aliases/prompt for a fresh machine |
| `script/fonts.sh <dir>` | install `.ttf` fonts into `~/.fonts` |

## Install

```sh
git clone https://github.com/ayoubelouardi/dot.git ~/.config/dot
bash ~/.config/dot/script/install.sh
```

`install.sh` installs a few base packages, links the files/directories listed
in the script, and moves any existing config to `<path>.bak.<timestamp>` before
linking, so nothing is lost. Reload the shell (`upbash`) or log in again after
running it.

## Status bar

`sway/status.sh` is called by the Sway bar (`status_command` in `sway/config`)
and prints one compact Pango-markup line with short prefixes: `C` CPU
(load/temp/freq/fan), `M` memory, `D` disk, `B` battery (red when low, green
with ⚡ when charging), `N` network + throughput, `BT` Bluetooth, `P` power draw,
the next prayer countdown, and the date + clock. Empty modules are skipped and weather
is intentionally not included. `sway/config` enables `pango_markup` explicitly
for the colored spans.

## Dependencies

See `todo.md` for the package checklist (Sway ecosystem, network/battery tools,
fonts, etc.). Most modules degrade gracefully when a tool is missing.
