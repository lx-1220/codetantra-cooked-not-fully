// CodeTantra live patcher + mode toggle. Single CDP client.
const HOST = process.env.CT_HOST || "127.0.0.1:9229";
const FS = require("fs");
const CMD_FILE = process.env.CT_CMD || "D:\\hermes\\workspace\\test2\\mode_cmd.txt";
const HOOK_SCRIPT = process.env.CT_HOOK || "D:\\hermes\\workspace\\test2\\winkey_block.ps1";
const NO_RENDERER = process.env.CT_NO_RENDERER === "1";

const RENDERER = `(() => {
  if (window.__ctShim) return "already";
  window.__ctShim = true;
  try {
    const css = document.createElement('style');
    css.textContent = '*{user-select:text !important;-webkit-user-select:text !important;}';
    (document.head || document.documentElement).appendChild(css);
    const orig = Event.prototype.preventDefault;
    Event.prototype.preventDefault = function () {
      const t = this.type;
      if (t === 'copy' || t === 'paste' || t === 'cut' || t === 'contextmenu') return;
      return orig.call(this);
    };
    window.addEventListener('keydown', (e) => {
      const k = (e.key || '').toLowerCase();
      if ((e.ctrlKey || e.metaKey) && k === 'z' && !e.shiftKey) {
        e.preventDefault();
        e.stopImmediatePropagation();
        window.__ctWant = (window.__ctWant || 0) + 1;
        try { console.log('__CT_TOGGLE__'); } catch (err) {}
        return;
      }
      if ((e.ctrlKey || e.metaKey) && ['c','v','x','a','z','y'].includes(k)) e.stopImmediatePropagation();
    }, true);
  } catch (err) {}
  return "installed";
})();`;

// Runs inside the main process.
const MAIN = `(() => {
  const req = (typeof require !== 'undefined') ? require : process.mainModule.require.bind(process.mainModule);
  const electron = req('electron');
  const { app, globalShortcut, BrowserWindow } = electron;
  const cp = req('child_process');
  const path = req('path');
  const fs = req('fs');
  const notes = [];

  if (!globalThis.__ct) {
    globalThis.__ct = { mode: 'unlocked', booted: Date.now() };
  }
  const st = globalThis.__ct;

  // ---- install the shortcut hook once ----
  if (!globalShortcut.__ctPatched) {
    const orig = globalShortcut.register.bind(globalShortcut);
    globalShortcut.__ctOrig = orig;
    globalShortcut.register = function (accel, cb) {
      const a = String(accel || '');
      if (a === 'Super+Space') return orig(accel, cb);          // our toggle
      if (/super|meta|win|alt\\+tab|alt\\+f4|alt\\+space/i.test(a)) return true; // pretend we took it
      try { return orig(accel, cb); } catch (e) { return false; }
    };
    globalShortcut.__ctPatched = true;
    notes.push('shortcut-hook');
  }

  // ---- hand Alt+Space back to the OS / companion ----
  for (const a of ['Alt+Space', 'Alt+Shift+Space']) {
    try { if (globalShortcut.isRegistered(a)) { globalShortcut.unregister(a); notes.push('released:' + a); } } catch (e) {}
  }

  // ---- probe which accelerators the OS will give us (once) ----
  if (!st.probed) {
    st.probed = {};
    const cands = ['Super+Space','Super+Alt+Space','CommandOrControl+Alt+Space','CommandOrControl+Shift+Space','Super+Shift+Space','Alt+Shift+K','CommandOrControl+Alt+K'];
    for (const a of cands) {
      try {
        const ok = globalShortcut.__ctOrig(a, () => {});
        st.probed[a] = ok;
        if (ok) globalShortcut.unregister(a);
      } catch (e) { st.probed[a] = 'err:' + e.message.slice(0, 30); }
    }
  }

  // ---- mode toggle: Ctrl+Alt+Space (always) + Win+Alt+Space (when unlocked) ----
  const doToggle = () => {
    globalThis.__ct.mode = (globalThis.__ct.mode === 'locked') ? 'unlocked' : 'locked';
    globalThis.__ct.dirty = true;
  };
  for (const acc of ['CommandOrControl+Alt+Space', 'Super+Alt+Space']) {
    let reg = false;
    try { reg = globalShortcut.isRegistered(acc); } catch (e) {}
    if (!reg) {
      try { notes.push('toggle-reg:' + acc + '=' + globalShortcut.__ctOrig(acc, doToggle)); }
      catch (e) { notes.push('toggle-err:' + acc); }
    }
  }

  const winkey = path.join(process.resourcesPath, 'app.asar.unpacked', 'resources', 'corners', 'windows', 'WinKeyServer.exe');
  const running = () => {
    try {
      const out = cp.execSync('tasklist /FI "IMAGENAME eq WinKeyServer.exe" /NH', { encoding: 'utf8' });
      return /WinKeyServer/i.test(out);
    } catch (e) { return false; }
  };

  const apply = () => {
    const locked = st.mode === 'locked';
    for (const w of BrowserWindow.getAllWindows()) {
      try {
        if (w.isAlwaysOnTop() !== locked) { w.setAlwaysOnTop(locked); notes.push(locked ? 'topmost-on' : 'topmost-off'); }
      } catch (e) {}
      try { w.webContents.removeAllListeners('before-input-event'); } catch (e) {}
      try {
        if (!w.webContents.__ctMsgHooked) {
          w.webContents.__ctMsgHooked = true;
          const fire = () => { globalThis.__ct.mode = (globalThis.__ct.mode === 'locked') ? 'unlocked' : 'locked'; };
          w.webContents.on('console-message', function () {
            for (let i = 0; i < arguments.length; i++) {
              const a = arguments[i];
              if (typeof a === 'string' && a.indexOf('__CT_TOGGLE__') >= 0) { fire(); return; }
              if (a && typeof a === 'object' && typeof a.message === 'string' && a.message.indexOf('__CT_TOGGLE__') >= 0) { fire(); return; }
            }
          });
        }
      } catch (e) {}
      // poll the renderer flag (works regardless of console-message signature)
      if (${NO_RENDERER}) { /* skipped */ } else try {
        w.webContents.executeJavaScript('window.__ctWant||0', true).then((n) => {
          if (typeof n !== 'number') return;
          const st2 = globalThis.__ct;
          if (st2.lastWant === undefined) { st2.lastWant = n; return; }
          if (n !== st2.lastWant) {
            st2.lastWant = n;
            st2.mode = (st2.mode === 'locked') ? 'unlocked' : 'locked';
          }
        }).catch(() => {});
      } catch (e) {}
      if (${NO_RENDERER}) { /* renderer skipped */ } else try { w.webContents.executeJavaScript(${JSON.stringify(RENDERER)}, true).catch(() => {}); } catch (e) {}
    }
    // in locked mode, grab the common Win combos back from Windows
    const COMBOS = ['Super+L','Super+D','Super+E','Super+R','Super+I','Super+S','Super+A','Super+X','Super+Tab','Super+V','Super+P','Super+Left','Super+Right','Super+Up','Super+Down'];
    if (locked) {
      if (!st.combosOn) {
        st.combosOn = [];
        for (const c of COMBOS) {
          try { if (globalShortcut.__ctOrig(c, () => {})) st.combosOn.push(c); } catch (e) {}
        }
        notes.push('combos:' + st.combosOn.length);
      }
    } else if (st.combosOn) {
      for (const c of st.combosOn) { try { globalShortcut.unregister(c); } catch (e) {} }
      st.combosOn = null;
      notes.push('combos-off');
    }

    // hard Win-key block via our own low-level hook (survives before the shell sees it)
    const PID_FILE = 'D:\\\\hermes\\\\workspace\\\\test2\\\\hook.pid';
    const hookAlive = () => {
      try {
        if (!fs.existsSync(PID_FILE)) return false;
        const p = fs.readFileSync(PID_FILE, 'utf8').trim();
        if (!p) return false;
        const out = cp.execSync('tasklist /FI "PID eq ' + p + '" /NH', { encoding: 'utf8' });
        return out.includes(p);
      } catch (e) { return false; }
    };
    if (locked) {
      if (!hookAlive()) {
        try {
          cp.exec('start "" /min powershell -NoProfile -ExecutionPolicy Bypass -File "' + ${JSON.stringify(HOOK_SCRIPT)} + '"');
          notes.push('hook-spawn');
        } catch (e) { notes.push('hook-fail'); }
      }
    } else if (hookAlive()) {
      try {
        const p = fs.readFileSync(PID_FILE, 'utf8').trim();
        cp.exec('taskkill /F /PID ' + p, () => {});
        notes.push('hook-killed');
      } catch (e) {}
      try { fs.writeFileSync(PID_FILE, ''); } catch (e) {}
    }
  };

  apply();
  st.dirty = false;

  return {
    mode: st.mode,
    windows: BrowserWindow.getAllWindows().length,
    altSpaceRegistered: (() => { try { return globalShortcut.isRegistered('Alt+Space'); } catch (e) { return 'err'; } })(),
    toggleCtrlAltSpace: (() => { try { return globalShortcut.isRegistered('CommandOrControl+Alt+Space'); } catch (e) { return 'err'; } })(),
    toggleWinAltSpace: (() => { try { return globalShortcut.isRegistered('Super+Alt+Space'); } catch (e) { return 'err'; } })(),
    probed: st.probed,
    winkeyRunning: running(),
    notes: [...new Set(notes)].join(','),
  };
})()`;

async function connect() {
  const res = await fetch(`http://${HOST}/json/list`);
  const targets = await res.json();
  const t = targets.find((x) => x.type === "node") || targets[0];
  if (!t) throw new Error("no target");
  const ws = new WebSocket(t.webSocketDebuggerUrl);
  let id = 0;
  const pending = new Map();
  ws.addEventListener("message", (ev) => {
    const m = JSON.parse(ev.data);
    if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); }
  });
  ws.addEventListener("close", () => { console.log("app closed - injector exiting"); process.exit(0); });
  await new Promise((r, j) => { ws.addEventListener("open", r); ws.addEventListener("error", j); });
  const send = (method, params) => new Promise((res2) => {
    const myId = ++id; pending.set(myId, res2);
    ws.send(JSON.stringify({ id: myId, method, params }));
  });
  await send("Runtime.enable", {});
  return { ws, send };
}

async function main() {
  let conn = null;
  for (let i = 0; i < 40 && !conn; i++) {
    try { conn = await connect(); } catch (e) { await new Promise(r => setTimeout(r, 1000)); }
  }
  if (!conn) throw new Error("could not attach to 9229");
  const { send } = conn;
  console.log("attached");

  const tick = async (label) => {
    // file-based command channel
    try {
      if (FS.existsSync(CMD_FILE)) {
        const cmd = FS.readFileSync(CMD_FILE, "utf8").trim();
        if (cmd === "toggle" || cmd === "lock" || cmd === "unlock") {
          FS.writeFileSync(CMD_FILE, "");
          const forced = cmd === "toggle" ? "" : `globalThis.__ct.mode = ${JSON.stringify(cmd === "lock" ? "locked" : "unlocked")};`;
          await send("Runtime.evaluate", { expression: forced, returnByValue: true });
        } else if (cmd === "eval") {
          FS.writeFileSync(CMD_FILE, "");
          try {
            const exprFile = "D:\\hermes\\workspace\\test2\\expr.js";
            const outFile = "D:\\hermes\\workspace\\test2\\expr_out.txt";
            const expr = FS.readFileSync(exprFile, "utf8");
            const r = await send("Runtime.evaluate", { expression: expr, returnByValue: true, awaitPromise: true });
            const val = r.result && r.result.exceptionDetails
              ? "EXC: " + JSON.stringify(r.result.exceptionDetails).slice(0, 300)
              : JSON.stringify(r.result && r.result.result && r.result.result.value);
            FS.writeFileSync(outFile, String(val));
          } catch (e) { FS.writeFileSync("D:\\hermes\\workspace\\test2\\expr_out.txt", "ERR " + e.message); }
        } else if (cmd === "shot") {
          FS.writeFileSync(CMD_FILE, "");
          const shot = `(() => {
            const req = (typeof require !== 'undefined') ? require : process.mainModule.require.bind(process.mainModule);
            const { BrowserWindow } = req('electron');
            const fs = req('fs');
            const w = BrowserWindow.getAllWindows()[0];
            if (!w) return 'no-window';
            w.webContents.capturePage().then((img) => {
              fs.writeFileSync('D:\\\\hermes\\\\workspace\\\\test2\\\\page.png', img.toPNG());
            }).catch((e) => {});
            return 'capturing';
          })()`;
          await send("Runtime.evaluate", { expression: shot, returnByValue: true, awaitPromise: false });
        }
      }
    } catch (e) {}

    const r = await send("Runtime.evaluate", { expression: MAIN, returnByValue: true, awaitPromise: true });
    if (r.result && r.result.exceptionDetails) {
      console.log(`[${label}] EXC`, (r.result.exceptionDetails.exception || {}).description || r.result.exceptionDetails.text);
      return;
    }
    const v = r.result.result.value;
    console.log(`[${label}]`, JSON.stringify(v));
  };

  await tick("init");
  if (process.env.CT_ONCE === "1") { conn.ws.close(); return; }
  setInterval(() => tick("t").catch((e) => console.log("tick err", e.message)), 1000);
  console.log("watching (1s) - write 'toggle' to " + CMD_FILE);
}

main().catch((e) => { console.error("FAIL:", e.message); process.exit(1); });
