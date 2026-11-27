# Shelf

A macOS app that shows your Claude Code CLI sessions in a sidebar. Each session runs in a terminal in the app,
on this Mac or on a host over SSH.

## Download

From the [latest release](https://github.com/eghazisaeedi/shelf/releases/tag/latest):

| File | What it is |
|---|---|
| `Shelf.zip` | The app (Apple silicon Macs). |
| `Shelf.shelfupdate` | An update for an installed Shelf. |
| `Shelf-headless.tgz` | Phone access without the app, for a Linux server or a cloud desktop. |

## Requirements

- macOS on Apple silicon
- The `claude` CLI on your `PATH`
- Optional: `tmux` (`brew install tmux`), to keep sessions running

## Install

1. Unzip `Shelf.zip` and move `Shelf.app` to `~/Applications`.
2. The app is not signed by Apple, so macOS blocks it the first time. Run this one time:

   ```
   xattr -dr com.apple.quarantine ~/Applications/Shelf.app
   ```

   Or open the app, click **Done**, then click **Open Anyway** in **System Settings > Privacy & Security**.

## Updates

Shelf updates itself from this repository's latest release. It checks at start and every 6 hours, shows **↑ Update**
in the top bar when a newer version is there, and asks before it installs. **Shelf > Check for Updates…** checks now.

On a server: `shelf-server update`.

## Headless (server)

```
tar -xzf Shelf-headless.tgz && ./shelf-headless/shelf-server start --tunnel "<your tunnel command>"
```

The full guide is in the app: **Help**.
