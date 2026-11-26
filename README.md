<p align="center"><img src="icon/AppIcon.png" width="128" alt="PilotLight icon"></p>

# PilotLight

A tiny macOS menu bar app that keeps one command running and shows whether it is alive.

Made for long-lived commands such as an `ssh -L` tunnel, but any command works. The light shows the state. The menu lets you start, restart or stop the command and shows its latest errors.

<p align="center">
  <img src="docs/menu-running.png" width="216" alt="Menu while the command runs: lit flame, Running, Restart, Stop">
  &nbsp;&nbsp;
  <img src="docs/menu-stopped.png" width="535" alt="Menu after the command stopped: stale flame, Stopped, and the ssh error">
</p>

- **Status light**: pick a preset, any SF Symbol, text, a pill badge, or your own logo as an SVG or PNG, with per-state color and opacity.
- **Errors in the menu**: the last lines the command printed before it stopped. The full log is at `~/Library/Logs/PilotLight.log`.
- **Port check**: for `ssh -L` forwards, the light is on only once the local port accepts connections.
- **Launch at login**, no Dock icon, and settings stay on your Mac.

## Install

1. Download `PilotLight.zip` from [Releases](https://github.com/BraindeadDogge/PilotLight/releases/latest), unzip it, and move `PilotLight.app` to Applications.
2. Open it. PilotLight isn't notarized by Apple, so macOS blocks the first launch. Go to **System Settings → Privacy & Security**, click **Open Anyway**, and open it again. Or run:

   ```bash
   xattr -dr com.apple.quarantine /Applications/PilotLight.app
   ```

3. Settings opens on first launch. Enter your command and click **Apply & Restart**.

Requires macOS 14 or later, on Apple silicon or Intel.

## Usage

The command runs in a zsh login shell, so `~`, quotes and your Homebrew `PATH` work. Use a command that never prompts, because PilotLight has no terminal to answer with. For an SSH tunnel:

```bash
ssh -N -o BatchMode=yes -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -L 8080:localhost:80 user@host
```

Open Settings from the menu (⌘,) or by opening the app again while it runs.

<p align="center"><img src="docs/settings.png" width="480" alt="Settings: command, launch at login, and the light with a live preview"></p>

## Lights

Every preset, as the app draws it. Monochrome ones follow the menu bar like built-in icons. Colored ones stand out.

<p align="center"><img src="docs/lights.png" width="640" alt="All light presets on light and dark menu bars, running and stopped"></p>

**Your own logo.** The Flame preset is PilotLight's own logo, lit while running and gone stale when stopped. To use yours, for example your company's logo, choose **Image** in Settings and pick one picture for running and one for stopped. SVG and PNG both work.

## Build from source

```bash
./build.sh
```

This produces a universal `build.noindex/PilotLight.app` (kept out of Spotlight) and `dist/PilotLight.zip`. It needs the Xcode command line tools. `docs/make_images.sh` regenerates the pictures above with demo commands.

## Release

Push a version tag. GitHub Actions builds the app and attaches the zip to a new release.

```bash
git tag v0.1.0 && git push origin v0.1.0
```

## License

MIT
