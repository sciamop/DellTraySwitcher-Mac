# DellTraySwitcher-Mac

Menu bar app for macOS to switch Dell monitor inputs using DDC/CI.

## Requirements

1. Install `m1ddc` (recommended on Apple Silicon Macs):
   ```bash
   brew install m1ddc
   ```
2. Optional fallback backend:
   ```bash
   brew install ddcctl
   ```
3. Make sure your monitor supports DDC/CI and DDC/CI is enabled in monitor settings.

## Run

From this folder:

```bash
swift run
```

You should see a Dell icon in the menu bar.

## Start Automatically At Login

Install as a LaunchAgent (no Terminal window required):

```bash
./scripts/install_autostart.sh
```

This installs the built binary + config into:

- `~/Applications/DellTraySwitcher-Mac`

And installs the LaunchAgent:

- `~/Library/LaunchAgents/com.sciamop2.delltrayswitcher.mac.plist`

To remove it:

```bash
./scripts/uninstall_autostart.sh
```

## Configuration

Edit `config.json`:

```json
{
  "display": 1,
  "command": "m1ddc display {display} set input {input}",
  "0x0f": "DisplayPort 1",
  "0x11": "HDMI 1",
  "0x12": "HDMI 2",
  "0x1b": "USB-C"
}
```

- `display`: monitor index (`m1ddc display <index> ...`)
- `command`: shell command template; use `{display}` and `{input}` placeholders
- Input codes can be hex (`0x11`) or decimal (`17`)
- Any key other than `display` / `bus` is treated as an input option

## Find display index

```bash
m1ddc display list
```
If needed, test different display indices (`1`, `2`, etc.) for your monitor.

## Troubleshooting (`status 255`)

If you see:

- `Failed to acquire framebuffer device for display`
- `Command failed with status 255`

then `ddcctl` cannot access DDC on your current macOS/display path.

Try:

1. Run in terminal:
   ```bash
   m1ddc display 1 set input 17
   ```
2. If that fails, test with admin privileges:
   ```bash
   ddcctl -d 1 -i 17
   ```
3. Connect monitor directly (avoid docks/KVM/USB hubs that block DDC).
4. Enable DDC/CI in monitor OSD.
5. Use another backend tool and update `command` in `config.json`.

Example fallback command chain:

```json
"command": "m1ddc display {display} set input {input} || ddcctl -d {display} -i {input}"
```
