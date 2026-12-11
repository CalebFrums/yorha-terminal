# YoRHa Terminal -- NVIDIA overlay fix for Wallpaper Engine web wallpapers.
#
# The problem: NVIDIA's driver has a built-in profile called "Wallpaper Engine" that lists webwallpaper64.exe,
# the program Wallpaper Engine runs every web wallpaper in. NVIDIA's overlay treats programs in a profile as
# games, and its block list covers Wallpaper Engine's main programs (wallpaper32.exe, wallpaper64.exe) but not
# this one. So while any web wallpaper runs, the overlay can lock onto the wallpaper instead of your game:
# "Press Alt+Z" pops up on the desktop and Game Filters say "Run a supported game".
#
# The fix: take webwallpaper64.exe out of that profile. This script does that with NVIDIA's own driver settings
# API (nvapi64.dll), the same call NVIDIA Profile Inspector makes when you remove an application from a profile.
# It changes nothing else, needs no admin rights, sends nothing anywhere, and -Restore puts the entry back.
#
#   NvidiaOverlayFix.ps1            show where webwallpaper64.exe is now
#   NvidiaOverlayFix.ps1 -Remove    take it out of the "Wallpaper Engine" profile (the fix)
#   NvidiaOverlayFix.ps1 -Restore   put it back (undo)
#
# Restart Wallpaper Engine (or your PC) after -Remove or -Restore. A clean driver reinstall may bring the entry
# back; if the problem returns, run -Remove again.
# Part of https://github.com/CalebFrums/yorha-terminal (MIT license).
param([switch]$Remove, [switch]$Restore)

$ErrorActionPreference = 'Stop'

if (-not [Environment]::Is64BitOperatingSystem) { Write-Host '[ERROR] This fix is for 64-bit Windows.'; exit 2 }
$nvapi = Join-Path $env:SystemRoot 'System32\nvapi64.dll'
if (-not (Test-Path $nvapi)) {
  Write-Host '[INFO] No NVIDIA driver found (nvapi64.dll is missing). This fix is only for NVIDIA graphics cards.'
  exit 2
}
if (-not [Environment]::Is64BitProcess) {
  Write-Host '[ERROR] Please run this in 64-bit PowerShell (the Fix and Undo .cmd files do that for you).'
  exit 2
}

$src = @'
using System;
using System.Runtime.InteropServices;
public static class YoRHaNvDrs {
  const int USTR = 2048;
  [StructLayout(LayoutKind.Sequential, Pack = 8, CharSet = CharSet.Unicode)]
  public struct APP {
    public uint version; public uint isPredefined;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = USTR)] public string appName;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = USTR)] public string userFriendlyName;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = USTR)] public string launcher;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = USTR)] public string fileInFolder;
    public uint flags;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = USTR)] public string commandLine;
  }
  [StructLayout(LayoutKind.Sequential, Pack = 8, CharSet = CharSet.Unicode)]
  public struct PROFILE {
    public uint version;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = USTR)] public string profileName;
    public uint gpuSupport; public uint isPredefined; public uint numOfApps; public uint numOfSettings;
  }
  [DllImport("nvapi64.dll", EntryPoint = "nvapi_QueryInterface", CallingConvention = CallingConvention.Cdecl)]
  static extern IntPtr QI(uint id);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FnVoid();
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FnOutHandle(out IntPtr h);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FnHandle(IntPtr h);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FnFindApp(IntPtr s, IntPtr name, ref IntPtr prof, ref APP app);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FnFindProfile(IntPtr s, IntPtr name, ref IntPtr prof);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FnProfInfo(IntPtr s, IntPtr prof, ref PROFILE info);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FnApp(IntPtr s, IntPtr prof, ref APP app);

  // nvapi_QueryInterface ids, as used by NVIDIA Profile Inspector (Native/NVAPI/NvapiDrsWrapper.cs).
  const uint ID_INITIALIZE = 0x0150E828, ID_CREATE_SESSION = 0x0694D52E, ID_LOAD = 0x375DBD6B,
    ID_SAVE = 0xFCBC7E14, ID_DESTROY_SESSION = 0xDAD9CFF8, ID_FIND_APP = 0xEEE566B2,
    ID_FIND_PROFILE = 0x7E4A9A0B, ID_PROFILE_INFO = 0x61CD6FD6, ID_DELETE_APP_EX = 0xC5EA85A1,
    ID_CREATE_APP = 0x4347A9DE;
  const int NVAPI_EXECUTABLE_NOT_FOUND = -166;

  static T F<T>(uint id) where T : class {
    IntPtr p = QI(id);
    if (p == IntPtr.Zero) throw new Exception("this NVIDIA driver does not offer function 0x" + id.ToString("X8"));
    return Marshal.GetDelegateForFunctionPointer(p, typeof(T)) as T;
  }
  static uint Ver<T>(int v) { return (uint)(Marshal.SizeOf(typeof(T)) | (v << 16)); }
  static IntPtr UStr(string s) {
    IntPtr b = Marshal.AllocHGlobal(USTR * 2);
    for (int i = 0; i < USTR * 2; i += 2) Marshal.WriteInt16(b, i, 0);
    for (int i = 0; i < s.Length && i < USTR - 1; i++) Marshal.WriteInt16(b, i * 2, (short)s[i]);
    return b;
  }
  static void Check(int r, string what) { if (r != 0) throw new Exception(what + " failed (NvAPI status " + r + ")"); }
  public const string EXE = "webwallpaper64.exe";
  public const string PROFILE_NAME = "Wallpaper Engine";

  // Returns the profile webwallpaper64.exe is in after the action ("" = none) on the first line, then a message.
  public static string Run(string mode) {
    Check(F<FnVoid>(ID_INITIALIZE)(), "NvAPI_Initialize");
    IntPtr s;
    Check(F<FnOutHandle>(ID_CREATE_SESSION)(out s), "DRS_CreateSession");
    IntPtr exeName = UStr(EXE), profName = UStr(PROFILE_NAME);
    try {
      Check(F<FnHandle>(ID_LOAD)(s), "DRS_LoadSettings");
      IntPtr prof = IntPtr.Zero;
      APP app = new APP(); app.version = Ver<APP>(4);
      int r = F<FnFindApp>(ID_FIND_APP)(s, exeName, ref prof, ref app);
      if (r != 0 && r != NVAPI_EXECUTABLE_NOT_FOUND) Check(r, "DRS_FindApplicationByName");
      string current = "";
      if (r == 0) {
        PROFILE info = new PROFILE(); info.version = Ver<PROFILE>(1);
        Check(F<FnProfInfo>(ID_PROFILE_INFO)(s, prof, ref info), "DRS_GetProfileInfo");
        current = info.profileName;
      }
      if (mode == "remove" && r == 0) {
        Check(F<FnApp>(ID_DELETE_APP_EX)(s, prof, ref app), "DRS_DeleteApplicationEx");
        Check(F<FnHandle>(ID_SAVE)(s), "DRS_SaveSettings");
        return "\nRemoved " + EXE + " from the \"" + current + "\" profile.";
      }
      if (mode == "restore" && r != 0) {
        IntPtr wp = IntPtr.Zero;
        Check(F<FnFindProfile>(ID_FIND_PROFILE)(s, profName, ref wp), "DRS_FindProfileByName");
        APP add = new APP(); add.version = Ver<APP>(4);
        add.appName = EXE; add.userFriendlyName = ""; add.launcher = ""; add.fileInFolder = ""; add.commandLine = "";
        Check(F<FnApp>(ID_CREATE_APP)(s, wp, ref add), "DRS_CreateApplication");
        Check(F<FnHandle>(ID_SAVE)(s), "DRS_SaveSettings");
        return PROFILE_NAME + "\nPut " + EXE + " back into the \"" + PROFILE_NAME + "\" profile.";
      }
      return current + "\n";
    } finally {
      Marshal.FreeHGlobal(exeName); Marshal.FreeHGlobal(profName);
      F<FnHandle>(ID_DESTROY_SESSION)(s);
    }
  }
}
'@

try {
  if (-not ('YoRHaNvDrs' -as [type])) { Add-Type -TypeDefinition $src -Language CSharp }
  $mode = if ($Remove) { 'remove' } elseif ($Restore) { 'restore' } else { 'status' }
  $out = [YoRHaNvDrs]::Run($mode) -split "`n", 2
  $now = $out[0]; $did = $out[1]
} catch {
  Write-Host ('[ERROR] ' + $_.Exception.Message)
  exit 1
}

if ($did) { Write-Host ('[OK] ' + $did) }
if ($now) {
  Write-Host ("[STATUS] webwallpaper64.exe is in NVIDIA's `"$now`" profile, so the NVIDIA overlay treats web wallpapers as games.")
  if (-not $Restore) { Write-Host '         Run Fix-NVIDIA-Overlay.cmd (or this script with -Remove) to fix it.' }
} else {
  Write-Host "[STATUS] webwallpaper64.exe is in no NVIDIA profile, so the NVIDIA overlay does not treat web wallpapers as games."
  if ($Remove -and -not $did) { Write-Host '         Nothing to change: it was already fixed.' }
}
if ($did) { Write-Host '[NEXT] Restart Wallpaper Engine (or your PC) so the wallpaper starts fresh.' }
exit 0
