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
| `i3status-rust/` | async status-bar config + helper scripts for fan/power/Bluetooth |
| `script/install.sh` | link all dotfiles into `$HOME` (backs up anything it replaces) |
| `script/install-single.sh <app>` | link one config directory only |
| `script/update.sh` | apt/snap/npm system update (run via `yupdate`) |
| `script/fanctrl.sh` | CLI fan level control via thinkfan config + SIGHUP reload (`curve` restores the temperature curve) |
| `script/thinkfan.conf` | temperature → fan level curve for `/etc/thinkfan.conf` |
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

The bar uses `i3status-rs` with `i3status-rust/config.toml`. Its blocks update
independently (no shell loop spawning ten subprocesses every second) and keep
the compact layout: `C` CPU, `T` temperature, `M` memory, `D` disk, `B` battery
(red when low, green with ⚡ when charging), `N` network + throughput, `🌀` fan,
`P` power draw, `BT` Bluetooth and the date + clock. Weather is intentionally
not included.

Building it from source on Debian (the distro has no package):

```sh
sudo apt install libssl-dev libsensors-dev libpulse-dev
git clone --depth 1 https://github.com/greshake/i3status-rust /tmp/i3status-rust
cd /tmp/i3status-rust && cargo install --path . --locked
mkdir -p ~/.local/share/i3status-rust && cp -r files/* ~/.local/share/i3status-rust/
```

`sway/config` points `status_command` at `~/.cargo/bin/i3status-rs` with this
repo's config. `i3status-rs --doctor` checks fonts, icons and every block.

## Dependencies

See `todo.md` for the package checklist (Sway ecosystem, network/battery tools,
fonts, etc.). Most modules degrade gracefully when a tool is missing.
