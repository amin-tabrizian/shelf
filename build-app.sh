#!/bin/bash
# Builds Shelf.app: a renamed copy of Electron that runs the code in this folder.
# The app name in the menu bar, Dock and Command-Tab then reads "Shelf" instead of "Electron".
# Usage: ./build-app.sh [destination folder]   (default: ~/Applications)
#        ./build-app.sh --standalone            (a Shelf.zip in this folder to give to another person: the code
#                                                is inside the app, nothing to build; Apple silicon Macs only)
#        ./build-app.sh --update                (a Shelf.shelfupdate in this folder: only Shelf's own
#                                                code, for Shelf > Install Update in a standalone app)
#        ./build-app.sh --headless              (a Shelf-headless.tgz in this folder: phone access without the app,
#                                                for a Linux server or a cloud desktop; see shelf-server)
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
CODE_FILES=(main.js marked.js preload.js renderer.js index.html style.css settings.html settings.js pty_helper.py remote_list.py HELP.md phone.html)
# The headless package: what headless.js needs of the code (no window: no page of the app), and its launcher.
HEADLESS_FILES=(main.js headless.js phone.html pty_helper.py remote_list.py HELP.md shelf-server)
STANDALONE=0 UPDATE=0 HEADLESS=0
if [ "${1:-}" = "--standalone" ]; then STANDALONE=1; shift; fi
if [ "${1:-}" = "--update" ]; then UPDATE=1; shift; fi
if [ "${1:-}" = "--headless" ]; then HEADLESS=1; shift; fi

# Talk (talk.js) needs the AWS SDK, which is many files: here they become one file with talk.js (talk.bundle.js), for
# the update (where it goes at the end of main.js), the standalone app and the headless package. Without the SDK or
# esbuild in node_modules (npm install), the build goes on without Talk, and Shelf's settings say so.
TALK="$SRC/talk.bundle.js"
rm -f "$TALK"
if [ -x "$SRC/node_modules/.bin/esbuild" ] && [ -d "$SRC/node_modules/@aws-sdk/client-bedrock-runtime" ]; then
  (cd "$SRC" && node_modules/.bin/esbuild talk.js --bundle --platform=node --format=cjs --target=node18 --minify --log-level=warning --outfile=talk.bundle.js) \
    || { echo "Could not pack talk.js with the AWS SDK." >&2; exit 1; }
else
  echo "Note: this build has no Talk. For Talk, run npm install in $SRC (the AWS SDK and esbuild), then build again." >&2
fi

# Each build raises the version by 0.1 (1.0.0, 1.1.0, 1.2.0, ...), saved in package.json. About Shelf and Finder show it.
# The headless package takes the current version as it is (it is the same code, packed another way).
VERSION=$(node -e '
  const fs = require("fs"), f = process.argv[1], p = JSON.parse(fs.readFileSync(f, "utf8"));
  if (process.argv[2] === "1") { console.log(p.version || "1.0.0"); process.exit(0); }
  const [maj, min] = String(p.version || "1.0.0").split(".").map(Number);
  p.version = `${maj || 1}.${(min || 0) + 1}.0`;
  fs.writeFileSync(f, JSON.stringify(p, null, 2) + "\n");
  console.log(p.version);' "$SRC/package.json" "$HEADLESS")
APP_JSON="{ \"name\": \"shelf\", \"productName\": \"Shelf\", \"version\": \"$VERSION\", \"main\": \"main.js\" }"

if [ "$UPDATE" = 1 ]; then
  # One JSON file: the format, the version, and each code file in base64 (see installUpdate in main.js).
  OUT="$SRC/Shelf.shelfupdate" # one name for every version, so a link to it stays the same (Settings > Updates)
  (cd "$SRC" && node -e '
    const fs = require("fs"), [out, version, json, ...names] = process.argv.slice(1);
    const read = (n) => fs.readFileSync(n, "utf8");
    // Shelf installs only the file names it knows (UPDATE_FILES in main.js): the markdown library goes in
    // renderer.js, so that older versions take the update too. The help (HELP.md) goes at the end of main.js, as
    // globalThis.SHELF_HELP (see helpText there), and the phone page (phone.html) as globalThis.SHELF_PHONE_PAGE
    // (see phonePage there).
    const text = Object.fromEntries(names.filter((n) => n !== "marked.js" && n !== "HELP.md" && n !== "phone.html").map((n) => [n, read(n)]));
    text["renderer.js"] = read("marked.js") + "\n" + text["renderer.js"];
    text["main.js"] += "\nglobalThis.SHELF_HELP = " + JSON.stringify(read("HELP.md")) + ";\n";
    text["main.js"] += "globalThis.SHELF_PHONE_PAGE = " + JSON.stringify(read("phone.html")) + ";\n";
    // Talk with the AWS SDK (talk.bundle.js, when this build made one): as a function, so that its code runs only
    // when Talk is used (see talkLib in main.js).
    if (fs.existsSync("talk.bundle.js")) text["main.js"] += "globalThis.SHELF_TALK = () => { const module = { exports: {} }; ((module, exports) => {\n" + read("talk.bundle.js") + "\n})(module, module.exports); return module.exports; };\n";
    text["index.html"] = text["index.html"].replace(/ *<script src="marked.js"><\/script>\n/, "");
    const files = Object.fromEntries(Object.entries(text).map(([n, t]) => [n, Buffer.from(t).toString("base64")]));
    files["package.json"] = Buffer.from(json).toString("base64");
    fs.writeFileSync(out, JSON.stringify({ format: "shelf-update-1", version, files }));' "$OUT" "$VERSION" "$APP_JSON" "${CODE_FILES[@]}")
  echo "Built $OUT (version $VERSION)"
  exit 0
fi

if [ "$HEADLESS" = 1 ]; then
  # One folder, shelf-headless: unpack it anywhere on the server and run its shelf-server. It needs Node.js there,
  # not Electron; the terminal library goes along (the phone page shows a terminal with it).
  OUT="$SRC/Shelf-headless.tgz"
  TMP="$(mktemp -d)"
  D="$TMP/shelf-headless"
  mkdir -p "$D"
  (cd "$SRC" && cp "${HEADLESS_FILES[@]}" "$D/")
  if [ -f "$TALK" ]; then cp "$TALK" "$D/"; fi
  echo "$APP_JSON" > "$D/package.json"
  chmod +x "$D/shelf-server" "$D/headless.js"
  for m in xterm addon-fit addon-unicode11; do
    mkdir -p "$D/node_modules/@xterm/$m/lib"
    cp "$SRC/node_modules/@xterm/$m/lib/"*.js "$D/node_modules/@xterm/$m/lib/"
    [ -d "$SRC/node_modules/@xterm/$m/css" ] && cp -R "$SRC/node_modules/@xterm/$m/css" "$D/node_modules/@xterm/$m/"
    cp "$SRC/node_modules/@xterm/$m/LICENSE" "$D/node_modules/@xterm/$m/" 2>/dev/null || true
  done
  rm -f "$OUT"
  # (without the Mac's own extra files and attributes, which tar on Linux does not know)
  COPYFILE_DISABLE=1 tar --no-xattrs -czf "$OUT" -C "$TMP" shelf-headless
  rm -rf "$TMP"
  echo "Built $OUT (version $VERSION)"
  echo "On the server: tar -xzf Shelf-headless.tgz && ./shelf-headless/shelf-server start --tunnel \"<your tunnel command>\""
  exit 0
fi
OUT_ZIP="$SRC/Shelf.zip"
if [ "$STANDALONE" = 1 ]; then DEST_DIR="$(mktemp -d)"; else DEST_DIR="${1:-$HOME/Applications}"; fi
APP="$DEST_DIR/Shelf.app"
ELECTRON="$SRC/node_modules/electron/dist/Electron.app"
PLIST="$APP/Contents/Info.plist"

[ -d "$ELECTRON" ] || node "$SRC/node_modules/electron/install.js"

mkdir -p "$DEST_DIR"
rm -rf "$APP"
ditto "$ELECTRON" "$APP"

# Name and identity of the app.
/usr/libexec/PlistBuddy -c "Set :CFBundleName Shelf" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName Shelf" "$PLIST" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleDisplayName string Shelf" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier local.shelf.app" "$PLIST"

# Icon: the full-square Shelf icon, drawn here with the app's own code (drawIcon in main.js, between its "icon"
# lines), so it has the colors of this build; else the one the app drew on its start, or the Terminal icon.
ICON_PNG="$(mktemp -d)/shelf-icon-full.png"
cat > "$(dirname "$ICON_PNG")/draw.js" <<'DRAW'
const { app, BrowserWindow } = require("electron"), fs = require("fs");
const [src, out] = process.argv.slice(-2), text = fs.readFileSync(src, "utf8");
const code = text.slice(text.indexOf("// ---- icon:"), text.indexOf("// ---- icon end ----"));
const drawIcon = new Function("BrowserWindow", "Buffer", code + "\nreturn drawIcon;")(BrowserWindow, Buffer);
app.dock?.hide();
app.whenReady().then(async () => { try { fs.writeFileSync(out, await drawIcon(true)); } catch {} app.quit(); });
DRAW
"$SRC/node_modules/.bin/electron" "$(dirname "$ICON_PNG")/draw.js" "$SRC/main.js" "$ICON_PNG" >/dev/null 2>&1 || true
[ -s "$ICON_PNG" ] || ICON_PNG="$HOME/Library/Application Support/Shelf/shelf-icon-full.png"
[ -f "$ICON_PNG" ] || ICON_PNG="$(mktemp -d)/terminal.png"
[ -f "$ICON_PNG" ] || sips -s format png -Z 512 \
  /System/Applications/Utilities/Terminal.app/Contents/Resources/Terminal.icns --out "$ICON_PNG" >/dev/null
SET="$(mktemp -d)/shelf.iconset"
mkdir -p "$SET"
for s in 16 32 128 256 512; do
  sips -z $s $s "$ICON_PNG" --out "$SET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) "$ICON_PNG" --out "$SET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o "$APP/Contents/Resources/electron.icns"

mkdir -p "$APP/Contents/Resources/app"
RES="$APP/Contents/Resources/app"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$PLIST"
echo "$APP_JSON" > "$RES/package.json"
if [ "$STANDALONE" = 1 ]; then
  # loader.js starts the newest code: an installed update, or the code built in (builtin/, with the terminal library).
  B="$RES/builtin"
  mkdir -p "$B"
  echo "$APP_JSON" | sed 's/"main.js"/"loader.js"/' > "$RES/package.json"
  cp "$SRC/loader.js" "$RES/"
  (cd "$SRC" && cp "${CODE_FILES[@]}" "$B/")
  if [ -f "$TALK" ]; then cp "$TALK" "$B/"; fi
  echo "$APP_JSON" > "$B/package.json"
  for m in xterm addon-fit addon-web-links addon-unicode11 addon-webgl addon-search; do
    mkdir -p "$B/node_modules/@xterm/$m"
    cp -R "$SRC/node_modules/@xterm/$m/lib" "$B/node_modules/@xterm/$m/"
    [ -d "$SRC/node_modules/@xterm/$m/css" ] && cp -R "$SRC/node_modules/@xterm/$m/css" "$B/node_modules/@xterm/$m/"
    cp "$SRC/node_modules/@xterm/$m/LICENSE" "$B/node_modules/@xterm/$m/" 2>/dev/null || true
  done
else
  # A small loader that runs the code in this folder, so edits here take effect on the next start.
  printf 'require(%s);\n' "$(node -e 'console.log(JSON.stringify(process.argv[1]))' "$SRC/main.js")" > "$RES/main.js"
fi

# The changes above break Electron's signature; sign the copy again for this Mac only.
# With a "Shelf Local Signing" certificate in the keychain, the signature stays the same across builds,
# so macOS keeps its privacy answers (such as access to other apps' data). Without it, sign ad hoc.
IDENTITY=$(security find-identity -p codesigning 2>/dev/null | awk '/"Shelf Local Signing"/ {print $2; exit}')
[ "$STANDALONE" = 1 ] && IDENTITY="" # for another Mac: ad hoc (this Mac's certificate means nothing there)
codesign --force --deep --sign "${IDENTITY:--}" "$APP" >/dev/null || { echo "codesign failed" >&2; exit 1; }

if [ "$STANDALONE" = 1 ]; then
  rm -f "$OUT_ZIP"
  ditto -c -k --keepParent "$APP" "$OUT_ZIP" # keeps the app's links and signature, unlike zip
  rm -rf "$DEST_DIR"
  echo "Built $OUT_ZIP (version $VERSION)"
  exit 0
fi

echo "Built $APP (version $VERSION)"

# Keep alive on this Mac needs tmux. Offer to install it with Homebrew; without it, Shelf hides the option.
if ! command -v tmux >/dev/null 2>&1 && ! [ -x /opt/homebrew/bin/tmux ] && ! [ -x /usr/local/bin/tmux ]; then
  if command -v brew >/dev/null 2>&1 && [ -t 0 ]; then
    read -r -p "tmux is not installed. Shelf needs it to keep sessions running after it quits. Install it with Homebrew? [y/N] " ans
    case "$ans" in [yY]*) brew install tmux ;; esac
  else
    echo "Note: install tmux (brew install tmux) to keep sessions running after Shelf quits."
  fi
fi
