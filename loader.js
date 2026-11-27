// Start-up of the standalone Shelf.app (see build-app.sh --standalone). It runs the newest code: an update
// installed with Shelf > Install Update (in <userData>/code/<version>), or else the code built into the app
// (builtin/). An update that did not get as far as its first window last time is set aside and not used again.
const { app, ipcMain } = require("electron");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const BUILTIN = path.join(__dirname, "builtin");
const CODE = path.join(app.getPath("userData"), "code");
const TRYING = path.join(CODE, ".trying"); // the version that is starting now
const versionOf = (dir) => JSON.parse(fs.readFileSync(path.join(dir, "package.json"), "utf8")).version;
const newer = (a, b) => { // a newer than b ("1.10.0" > "1.9.0")
  const x = a.split(".").map(Number), y = b.split(".").map(Number);
  for (let i = 0; i < 3; i++) if ((x[i] || 0) !== (y[i] || 0)) return (x[i] || 0) > (y[i] || 0);
  return false;
};

// The code folders to try, newest first, ending with the built-in one.
function candidates() {
  const builtin = versionOf(BUILTIN);
  let failed = null;
  try { failed = fs.readFileSync(TRYING, "utf8").trim(); } catch {}
  if (failed) setAside(path.join(CODE, failed));
  let names = [];
  try { names = fs.readdirSync(CODE).filter((n) => /^\d+\.\d+\.\d+$/.test(n)); } catch {}
  names = names.filter((n) => newer(n, builtin)).sort((a, b) => (newer(a, b) ? -1 : 1));
  const out = [];
  for (const n of names) {
    const dir = path.join(CODE, n);
    try {
      if (versionOf(dir) !== n) continue;
      new vm.Script(fs.readFileSync(path.join(dir, "main.js"), "utf8")); // a syntax error: try the next one
      // The terminal library stays in the app: the update's folder links to it (again, in case the app moved).
      const link = path.join(dir, "node_modules");
      fs.rmSync(link, { force: true, recursive: true });
      fs.symlinkSync(path.join(BUILTIN, "node_modules"), link);
      out.push({ dir, version: n });
    } catch {}
  }
  return [...out, { dir: BUILTIN, version: builtin, builtin: true }];
}
// An update that does not start is renamed <version>.failed and not tried again.
function setAside(dir) {
  try {
    fs.rmSync(`${dir}.failed`, { recursive: true, force: true }); // (from an earlier try of the same version)
    fs.renameSync(dir, `${dir}.failed`);
  } catch {
    try { fs.rmSync(dir, { recursive: true, force: true }); } catch {} // not tried again, either way
  }
  fs.rmSync(TRYING, { force: true });
}

process.env.SHELF_LOADER = "1"; // main.js offers Install Update only under this loader
// Its first window set itself up (renderer.js ran without an error): the update works, so it is not set aside at
// the next start. Not on the page's load: a page whose code fails loads too.
ipcMain.once("shelf-started", () => fs.rmSync(TRYING, { force: true }));
for (const c of candidates()) {
  if (c.builtin) { require(path.join(c.dir, "main.js")); break; }
  fs.writeFileSync(TRYING, c.version); // still there at the next start if this one stops before its first window
  try {
    require(path.join(c.dir, "main.js"));
    break;
  } catch (e) {
    console.error(`Shelf ${c.version} did not start: ${e.stack || e}`);
    setAside(c.dir);
    // It may have registered handlers before failing; loading another main.js here would clash with them.
    // Start again: the failed one is set aside, so the next start skips it.
    app.relaunch();
    app.exit(0);
    break;
  }
}
