// Evaluate an expression in the CodeTantra main process and print the result.
const HOST = "127.0.0.1:9229";
const expr = process.argv[2];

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
  const wrapped = `(() => { const req = (typeof require !== 'undefined') ? require : process.mainModule.require.bind(process.mainModule); return (${expr}); })()`;
  const r = await send("Runtime.evaluate", {
    expression: wrapped, returnByValue: true, awaitPromise: true, includeCommandLineAPI: true,
  });
  if (r.result && r.result.exceptionDetails) {
    console.log("EXC:", JSON.stringify(r.result.exceptionDetails).slice(0, 400));
  } else {
    console.log(JSON.stringify(r.result && r.result.result && r.result.result.value, null, 1));
  }
  ws.close();
}
main().catch((e) => { console.error("FAIL:", e.message); process.exit(1); });
