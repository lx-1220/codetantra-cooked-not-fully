"use strict";
/*
 * CodeTantra-SEA lockdown neutralizer (switchable)
 *   CT_SHIM_SPAWN=0   -> let helper exes spawn (default: blocked)
 *   CT_SHIM_VERBOSE=1 -> log every spawn/execFile
 */
const electron = require("electron");
const cp = require("child_process");
const { EventEmitter } = require("events");

const ENV = process.env;
const BLOCK_SPAWN = ENV.CT_SHIM_SPAWN !== "0";
const VERBOSE = ENV.CT_SHIM_VERBOSE === "1";
const log = (...a) => { try { console.log("[SHIM]", ...a); } catch (e) {} };

/* ---------- 1. global shortcut theft ---------- */
try {
  const gs = electron.globalShortcut;
  const origRegister = gs.register.bind(gs);
  const STOLEN = /super|meta|win|alt\+tab|alt\+f4|commandorcontrol\+q/i;
  gs.register = function (accelerator, callback) {
    if (STOLEN.test(String(accelerator || ""))) { log("kept for OS:", accelerator); return true; }
    try { return origRegister(accelerator, callback); }
    catch (e) { log("register failed:", accelerator, e.message); return false; }
  };
  gs.registerAll = (accs, cb) => (accs || []).map((a) => gs.register(a, cb));
  log("globalShortcut patched");
} catch (e) { log("globalShortcut patch failed:", e.message); }

/* ---------- 2. before-input-event filter ---------- */
const ALLOW_MOD = new Set(["c", "v", "x", "a", "z", "y", "insert", "delete"]);
try {
  electron.app.on("browser-window-created", (_e, win) => {
    const wc = win.webContents;
    const origOn = wc.on.bind(wc);
    wc.on = function (event, fn) {
      if (event === "before-input-event" && typeof fn === "function") {
        const wrapped = function (ev, input) {
          try {
            const key = String((input && input.key) || "").toLowerCase();
            const mod = input && (input.control || input.meta);
            if ((mod && ALLOW_MOD.has(key)) || key === "meta" || key === "super" || key === "win") {
              ev.preventDefault = function () {};
              ev.stopPropagation = function () {};
            }
          } catch (e) {}
          return fn.call(this, ev, input);
        };
        return origOn(event, wrapped);
      }
      return origOn(event, fn);
    };
  });
  log("before-input-event patched");
} catch (e) { log("before-input-event patch failed:", e.message); }

/* ---------- 3. renderer injection ---------- */
const INJECT = `(() => {
  if (window.__ctShim) return "already";
  window.__ctShim = true;
  const css = document.createElement('style');
  css.textContent = '*{user-select:text !important;-webkit-user-select:text !important;}';
  (document.head || document.documentElement).appendChild(css);
  const orig = Event.prototype.preventDefault;
  Event.prototype.preventDefault = function () {
    if (this.type === 'copy' || this.type === 'paste' || this.type === 'cut' || this.type === 'contextmenu') return;
    return orig.call(this);
  };
  window.addEventListener('keydown', (e) => {
    const k = (e.key || '').toLowerCase();
    if ((e.ctrlKey || e.metaKey) && ['c','v','x','a','z','y'].includes(k)) e.stopImmediatePropagation();
  }, true);
  return "installed";
})();`;

try {
  electron.app.on("web-contents-created", (_e, wc) => {
    const run = () => wc.executeJavaScript(INJECT, true)
      .then((r) => { if (r === "installed") log("renderer inject:", String(wc.getURL()).slice(0, 60)); })
      .catch(() => {});
    wc.on("dom-ready", run);
    wc.on("did-navigate", run);
    wc.on("did-navigate-in-page", run);
  });
  log("renderer injection armed");
} catch (e) { log("renderer injection failed:", e.message); }

/* ---------- 4. native helper exes ---------- */
const BLOCKED = /(WinKeyServer|menubar|fastlist|nbdy|elder-wand|fileManagerHost|sigcheck)\.exe/i;

function fakeChild() {
  const c = new EventEmitter();
  const mk = () => {
    const s = new EventEmitter();
    s.setEncoding = () => s;
    s.write = () => true;
    s.end = () => {};
    s.destroy = () => {};
    s.readable = true;
    return s;
  };
  c.stdout = mk(); c.stderr = mk(); c.stdin = mk();
  c.pid = -1; c.killed = false; c.exitCode = 0; c.signalCode = null;
  c.kill = () => { c.killed = true; return true; };
  c.unref = () => {}; c.ref = () => {}; c.disconnect = () => {};
  setImmediate(() => {
    try { c.stdout.emit("data", ""); c.stderr.emit("data", ""); } catch (e) {}
    c.emit("spawn");
    c.emit("exit", 0, null);
    c.emit("close", 0, null);
  });
  return c;
}

try {
  const origSpawn = cp.spawn;
  cp.spawn = function (cmd, args, opts) {
    const name = String(cmd).split(/[\\/]/).pop();
    if (VERBOSE) log("spawn:", name);
    if (BLOCK_SPAWN && BLOCKED.test(String(cmd))) { log("BLOCKED spawn:", name); return fakeChild(); }
    return origSpawn.apply(this, arguments);
  };
  const origExecFile = cp.execFile;
  cp.execFile = function (file, args, opts, cb) {
    const name = String(file).split(/[\\/]/).pop();
    if (VERBOSE) log("execFile:", name);
    if (BLOCK_SPAWN && BLOCKED.test(String(file))) {
      log("BLOCKED execFile:", name);
      if (typeof opts === "function") cb = opts;
      if (typeof cb === "function") setImmediate(() => cb(null, "", ""));
      return fakeChild();
    }
    return origExecFile.apply(this, arguments);
  };
  log("child_process patched", BLOCK_SPAWN ? "(blocking helpers)" : "(helpers allowed)");
} catch (e) { log("child_process patch failed:", e.message); }

log("shim loaded");
