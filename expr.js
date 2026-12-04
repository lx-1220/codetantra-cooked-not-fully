(() => {
  const req = (typeof require !== 'undefined') ? require : process.mainModule.require.bind(process.mainModule);
  const { BrowserWindow } = req('electron');
  const w = BrowserWindow.getAllWindows()[0];
  return w.webContents.executeJavaScript(`(() => ({ shim: !!window.__ctShim, want: typeof window.__ctWant, net: typeof window.__ctNet, sel: getComputedStyle(document.body).userSelect }))()`, true);
})()
