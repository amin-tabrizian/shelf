# Shelf

A macOS desktop app that shows your Claude Code CLI sessions in a sidebar.
Each session runs in a terminal in the app.

## Requirements

- macOS
- Node.js and npm
- The `claude` CLI on your `PATH`

## Install

1. Put the `shelf` folder in a permanent location, for example `~/shelf`.

2. Open a terminal in the `shelf` folder.
3. Run these commands:

   ```
   npm install
   ./build-app.sh
   ```

   The script downloads Electron, so it can take one minute.
   It puts `Shelf.app` in `~/Applications`.

Do not move the `shelf` folder after the build.
`Shelf.app` runs the code in this folder.
If you move the folder, run `./build-app.sh` again.

### Give the app to another person

To make one file that another person can use without a build, run `./build-app.sh --standalone`.
The script puts `Shelf.zip` in the code folder. The app in the file contains the code.
The app operates only on Mac computers with Apple silicon.

The other person does these steps:

1. Unzip `Shelf.zip` and move `Shelf.app` to `~/Applications`.
2. Open `Shelf.app`. macOS does not open it, because the app is not signed for other computers. Click **Done**.
3. Open **System Settings > Privacy & Security**. Click **Open Anyway** for Shelf, then confirm.
   Instead of steps 2 and 3, you can run `xattr -dr com.apple.quarantine ~/Applications/Shelf.app` one time.

### Give updates to other persons

To make an update, run `./build-app.sh --update`. The script puts `Shelf.shelfupdate` in the code folder.
The file contains only the code of Shelf (about 270 KB). Send the file to the other person.

The other person selects **Shelf > Install Update** and selects the file. Shelf asks to install, then restarts.
macOS does not show a warning for an update.

- Each build increases the version by 0.1. Shelf installs only a version that is newer than the version it has.
- Nothing checks who made an update file. Tell the other persons to install only the files that they get from you.
- If an update does not start, Shelf starts the version before it.
- An update cannot change Electron or the terminal library. For these changes, send a new `Shelf.zip`.

## Start the app

Use one of these methods:

- Push Command-Space, type `Shelf`, and push Enter.
- Open `~/Applications/Shelf.app` in Finder.
- Run `open -a ~/Applications/Shelf.app` in a terminal.

To keep the app in the Dock, right-click its Dock icon and select **Options > Keep in Dock**.

## Optional: add a `shelf` command

1. Add this line to `~/.zshrc`:

   ```
   shelf() { open -a ~/Applications/Shelf.app --args "$@"; }
   ```

2. Open a new terminal.
3. Type `shelf` to start the app.

To show only the sessions in some folders, add the folders after the command:

```
shelf ~/work ~/projects
```

## Use the app

- To open a session, click it in the sidebar.
- To start a session, click **New session** (Command-N), select a folder, type a task, and push Enter.
- To pin, rename, archive, or stop a session, click **⋯** or right-click the session.
- To give a file path to a session, drag the file onto the terminal. Claude attaches images.
- A session of this Mac can continue after you quit the app. Click **⋯** and select **Keep running after Shelf quits**.
  This option needs `tmux` (`brew install tmux`). When the Mac sleeps, the session also stops until the Mac wakes.
- To show a session to the right of the selected session, Command-click it, or click **⋯** and select **Open side by side**. To show it below the selected session, Option-Command-click it, or select **Open below**. You can split each part again in the two directions, up to 6 sessions. To change the size of a part, drag the line between two parts. To swap two sessions, drag the title of a session onto the other session.
- To hide a session, click **⋯** and select **Archive**. Claude Code deletes old conversations itself (after 30 days, by default).
- A grey dot that pulses slowly shows that a session does work in the background (agents, shells, monitors, or cron jobs).
- To search the sessions, push Command-K.
- The **Session** menu has keyboard shortcuts for the actions of the open session, for example Shift-Command-P to pin it. The **⋯** menu of a session shows the same shortcuts.
- To find text in the open terminal, push Command-F. Push Command-G for the next match.
- To go to the start of the conversation, push Command-Up Arrow. To go to the end, push Command-Down Arrow.
- Shelf starts Claude in its fullscreen rendering mode. In this mode, a resize wraps all the text again. To scroll, use the mouse wheel or PgUp and PgDn. To use the usual mode, select **View > Claude Fullscreen Rendering**. The change applies to sessions that start after it.
- To open a shell, click **Terminal** or push Command-J. The shells are tabs, and all sessions of one host use the same tabs. For a remote session, the shells run on the host. To open a new tab in the folder of the session, click **＋**.
- To hide or show the sidebar, push Command-\\.

## Remote sessions (SSH)

The app can show and run the Claude sessions of a remote host, for example a cloud desktop.

1. Make sure that `ssh <host>` works in a terminal without a password prompt.
2. Click the connection list at the bottom of the sidebar, and select **Add remote host…**.
3. Type the SSH host name or alias, and push Enter.

The connection list has **This Mac** and each host.
The sidebar shows the sessions of the selected connection.
New sessions start on the selected connection.
To remove a host, select the host in the list, open the list again, and select **Remove**.

By default, a remote session stops when you quit the app or the connection stops.
To keep a session alive, click **⋯** on the session and select **Keep alive after disconnect**.
For a new session, click **keep alive** on the home screen, or push ⌘L.
With this option, the session runs in `tmux` on the host, and Claude continues when you disconnect.
When you open the session again, the app connects to the same Claude.
To stop a kept session, click **⋯** and select **Stop session**.

To continue a session of this Mac on a host, click **⋯** on the session and select **Continue on <host>…**.
Type the folder on the host. The folder must contain the same project files, because the app copies only the conversation.
The session on this Mac does not change.
To continue a session of a host on this Mac, click **⋯** on the session and select **Continue on this Mac…**.

The host must have `python3` and the `claude` CLI. The option to keep sessions alive also needs `tmux`. If the host does not have `tmux`, Shelf does not show the option.
The app shows only the remote sessions that you started with the `claude` command.
If you drag a file onto a remote session, the app copies the file to `~/.cache/shelf/uploads` on the host.

## Workspaces (more than one Claude account)

A workspace is a Shelf window for one Claude account. Claude keeps the settings, the login, and the sessions of an account in a configuration folder. The default folder is `~/.claude`. A second account uses a different folder, for example `~/.claude-work` (refer to `CLAUDE_CONFIG_DIR` in the Claude Code documentation).

To add a workspace:

1. Select **Shelf > Settings** (Command-comma).
2. Click **Add workspace**.
3. Type a name for the workspace.
4. In **This Mac**, type the configuration folder on this Mac. To show only remote sessions, keep the field empty.
5. Optional: in **New sessions in**, type the folder where new sessions start on this Mac. If you keep the field empty, new sessions start in your home folder (`~`).
6. To add a remote host, click **Add host**. Type the SSH host name, the configuration folder on the host, and optionally the folder for new sessions on the host.
7. Click **Save**.

To open or close a workspace, select **File > Open Workspace**, then select the workspace. A check mark shows an open workspace. Each workspace opens in its own window. You can have 5 workspaces.

- When Shelf starts, the workspaces that were open when Shelf stopped open again.
- A workspace with a name shows the name at the top of the sidebar, on a color of the workspace.
- Shelf starts Claude with the configuration folder of the workspace.
- A session runs in one window at a time. If you open a session that another window shows, Shelf shows that window.
- When you close the window of a workspace, its sessions stop. Sessions with keep alive continue in tmux.

## Phone access

You can see and use your sessions in the browser of a phone, through a tunnel. You give the command of the tunnel (for example `tailscale serve {port}`), and Shelf runs it.
Shelf serves the page only on this Mac (`127.0.0.1`), and the tunnel does the login.
Refer to **Phone access** in **Help > Shelf Help** for the steps.

With **Talk** on (in **Settings** > **Talk**), the windows of the app and the phone page have a microphone. It is a voice chat with one assistant: a speech model (Amazon Nova Sonic, in your AWS account) hears you and answers. It gives your requests about your work to Claude in the open session and tells you the answer, and it opens and starts sessions.
`talk.js` has the code, and it needs the AWS SDK. `npm install` gets the SDK and `esbuild`, and `./build-app.sh` then puts them in the app, the update file and the headless package as one file.
Refer to **Talk** in the help.

On a computer without a screen (a Linux server, a cloud desktop), the headless package gives the same phone access without the app:

1. Run `./build-app.sh --headless`. The script puts `Shelf-headless.tgz` in the code folder.
2. Copy the file to the computer and run `tar -xzf Shelf-headless.tgz` there.
3. Run `./shelf-headless/shelf-server start --tunnel "<command>"`, with the command that starts your tunnel.

Refer to **Phone access without the app** in the help (`HELP.md`).

## Update the app

After a change to the code, quit the app and start it again.
You do not build again.
Run `./build-app.sh` again only after an Electron update.

## Run without Shelf.app

Run `npm start` in the `shelf` folder.
In this mode, the menu bar shows "Electron" instead of "Shelf".

## Notes

- A rename also sends `/rename` to Claude, so the new name shows in `claude --resume`.
  If Claude cannot do the rename, the app keeps the name only for itself.
- The app keeps pins, names, and the archive list in `~/Library/Application Support/Shelf/`.
- The status dots use the files in `~/.claude/sessions/`.
  Claude does not document these files, so a Claude update can stop the dots.
- The Changes panel shows the changes of each git repository in the session folder, to a depth of four folders.
- If the Claude desktop app is installed, the app uses its font.
  If it is not installed, the app uses the system font.
- When you quit the app, the app stops all the sessions that run in it.
- The signature of `Shelf.app` is valid only on the Mac that built it.
  Each user must run `./build-app.sh` on their own Mac.
- Optional: if the keychain has a code signing certificate named "Shelf Local Signing", `./build-app.sh` uses it.
  Then macOS keeps its privacy answers for the app after each build.
