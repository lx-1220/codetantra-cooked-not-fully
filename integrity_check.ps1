Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class Integ {
  [DllImport("kernel32.dll", SetLastError=true)] static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool OpenProcessToken(IntPtr proc, uint access, out IntPtr token);
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool GetTokenInformation(IntPtr tok, int cls, out int buf, int len, out int need);
  [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);

  public static string Level(int pid) {
    const uint PROCESS_QUERY_LIMITED_INFORMATION = 0x1000;
    const uint TOKEN_QUERY = 0x0008;
    const int TokenIntegrityLevel = 25;

    IntPtr proc = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid);
    if (proc == IntPtr.Zero) return "OpenProcess failed err=" + Marshal.GetLastWin32Error();
    IntPtr tok;
    if (!OpenProcessToken(proc, TOKEN_QUERY, out tok)) {
      int e = Marshal.GetLastWin32Error();
      CloseHandle(proc);
      return "OpenProcessToken failed err=" + e + " (5=access denied -> higher integrity)";
    }
    // TOKEN_MANDATORY_LABEL holds a SID; read its last sub-authority (the RID)
    IntPtr buf = Marshal.AllocHGlobal(1024);
    int need;
    bool ok = GetTokenInformationRaw(tok, TokenIntegrityLevel, buf, 1024, out need);
    string res;
    if (!ok) { res = "GetTokenInformation failed err=" + Marshal.GetLastWin32Error(); }
    else {
      // TOKEN_MANDATORY_LABEL { SID_AND_ATTRIBUTES { PSID Sid; DWORD Attributes; } }
      IntPtr sid = Marshal.ReadIntPtr(buf);
      byte subCount = Marshal.ReadByte(sid, 1);
      int lastRid = 0;
      for (int i = 0; i < subCount; i++) lastRid = Marshal.ReadInt32(sid, 8 + (i * 4));
      string name = lastRid >= 0x4000 ? "SYSTEM" : lastRid >= 0x3000 ? "HIGH (admin)" : lastRid >= 0x2000 ? "MEDIUM (normal)" : lastRid >= 0x1000 ? "LOW" : "?";
      res = "integrity=0x" + lastRid.ToString("X") + " -> " + name;
    }
    Marshal.FreeHGlobal(buf);
    CloseHandle(tok);
    CloseHandle(proc);
    return res;
  }

  [DllImport("advapi32.dll", SetLastError=true, EntryPoint="GetTokenInformation")]
  static extern bool GetTokenInformationRaw(IntPtr tok, int cls, IntPtr buf, int len, out int need);
}
"@
$name = $args[0]
if (-not $name) { $name = 'CodeTantra-SEA' }
$procs = @(Get-Process -Name $name -ErrorAction SilentlyContinue)
if ($procs.Count -eq 0) { Write-Output "not running: $name"; exit }
$p = $procs[0]
Write-Output ("pid=" + $p.Id + " " + [Integ]::Level($p.Id))
Write-Output ("this shell: " + [Integ]::Level($PID))
