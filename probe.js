// Probe the running CodeTantra main process over CDP.
const HOST = "127.0.0.1:9229";

const EXPR = `(() => {
  const req = (typeof require !== 'undefined') ? require : process.mainModule.require.bind(process.mainModule);
  const { BrowserWindow, app } = req('electron');
  const wins = BrowserWindow.getAllWindows();
  return wins.map((w, i) => ({
    i,
    title: w.getTitle(),
    url: (w.webContents.getURL() || '').slice(0, 50),
    alwaysOnTop: w.isAlwaysOnTop(),
    kiosk: w.isKiosk(),
    full: w.isFullScreen(),
    visible: w.isVisible(),
    focused: w.isFocused(),
    bounds: w.getBounds(),
  }));
})()`;

async function main() {
  const res = await fetch(`http://${HOST}/json/list`);
  const targets = await res.json();
  const t = targets.find((x) => x.type === "node") || targets[0];
  const ws = new WebSocket(t.webSocketDebuggerUrl);
  let id = 0;
  const pending = new Map();
  ws.addEventListener("message", (ev) => {
    const m = JSON.parse(ev.data);
    if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); }
  });
  await new Promise((r, j) => { ws.addEventListener("open", r); ws.addEventListener("error", j); });
  const send = (method, params) => new Promise((res2) => {
    const myId = ++id; pending.set(myId, res2);
    ws.send(JSON.stringify({ id: myId, method, params }));
  });
  await send("Runtime.enable", {});
  const r = await send("Runtime.evaluate", { expression: EXPR, returnByValue: true, awaitPromise: true });
  if (r.result && r.result.exceptionDetails) {
    console.log("EXC:", JSON.stringify(r.result.exceptionDetails).slice(0, 300));
  } else {
    console.log(JSON.stringify(r.result && r.result.result && r.result.result.value, null, 1));
  }
  ws.close();
}
main().catch((e) => { console.error("FAIL:", e.message); process.exit(1); });
