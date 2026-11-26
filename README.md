# PilotLight

A tiny macOS menu bar app that keeps one command running and shows whether it is alive.

Made for long-lived commands such as an `ssh -L` tunnel, but any command works. The light shows the state. The menu lets you start, restart or stop the command and shows its latest errors.

- **Status light**: pick a preset, any SF Symbol, text, a pill badge, or your own SVG/PNG, with per-state color and opacity.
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

## Build from source

```bash
./build.sh
```

This produces a universal `PilotLight.app` and `dist/PilotLight.zip`. It needs the Xcode command line tools.

## Release

Push a version tag. GitHub Actions builds the app and attaches the zip to a new release.

```bash
git tag v0.1.0 && git push origin v0.1.0
```

## License

MIT
