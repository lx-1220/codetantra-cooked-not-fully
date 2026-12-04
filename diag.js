const HOST = "127.0.0.1:9229";
const EXPRS = [
  "typeof require",
  "typeof process",
  "typeof process.mainModule",
  "process.mainModule ? typeof process.mainModule.require : 'none'",
  "(typeof require !== 'undefined' ? 'req-ok' : 'no-req')",
];

async function main() {
  const res = await fetch(`http://${HOST}/json/list`);
  const targets = await res.json();
  console.log("targets:", targets.map(t => `${t.type}:${t.title}`).join(" | "));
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
  for (const e of EXPRS) {
    const r = await send("Runtime.evaluate", { expression: e, returnByValue: true, awaitPromise: true });
    const v = r.result && r.result.result && r.result.result.value;
    const exc = r.result && r.result.exceptionDetails;
    console.log(`${e}  =>  ${exc ? "EXC: " + (exc.exception && exc.exception.description || exc.text) : JSON.stringify(v)}`);
  }
  ws.close();
}
main().catch((e) => { console.error("FAIL:", e.message); process.exit(1); });
