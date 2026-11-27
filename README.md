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

In **Settings > Updates**, set this link. Shelf checks it at start and every 6 hours:

```
https://github.com/eghazisaeedi/shelf/releases/download/latest/Shelf.shelfupdate
```

Or download `Shelf.shelfupdate` and select **Shelf > Install Update**.

## Headless (server)

```
tar -xzf Shelf-headless.tgz && ./shelf-headless/shelf-server start --tunnel "<your tunnel command>"
```

The full guide is in the app: **Help**.
