<#
  YoRHa Helper -- music buttons, real-keyboard typing and program shortcuts for the YoRHa Terminal wallpaper.

  Wallpaper Engine lets a wallpaper see what is playing but not control it, and it sends no key presses to
  wallpapers. This small helper fills both gaps on your own PC:
    - Music: the wallpaper's INTEL buttons ask it to press the Windows media keys (previous, play/pause,
      next), so it works with any player that answers media keys (Spotify, browsers, MusicBee, ...).
    - Typing: "TYPE ON PC KEYBOARD" in the calendar and schedule editors asks it to open a small text box.
      You type there with your real keyboard (input methods for Chinese, Japanese and Korean work too)
      and the text goes back to the wallpaper. It never reads keys typed anywhere else.
    - Shortcuts: the wallpaper's APPS place opens programs, shortcuts and files you added. You add each one
      in the helper's own Windows file window (ADD SHORTCUT in the wallpaper opens it); the helper keeps the
      list, and the wallpaper can only ask it to open an entry from that list by number. A page never sends a
      path or a command line, so it cannot make the helper start anything you did not choose yourself.
      Version 8 adds websites (ADD WEBSITE: you type the address, and optionally a name, in the helper's own
      box, and the helper fetches that site's icon once), scripts (.cmd, .bat and a .ps1 chosen with version 8,
      which runs instead of opening in Notepad; without a window only once you confirm it in the helper's own
      box) and your own icon for any shortcut (chosen in the helper's file window).
    - PC stats (version 6, idea and first version by SmolinskiP): INTEL > HARDWARE, the strip under every
      place screen and the hub box show processor, memory, graphics, disk, network, temperature and uptime,
      read from Windows performance counters (and nvidia-smi on NVIDIA cards) only while they are on screen.
      Version 7 reads graphics temperature the way Task Manager does, so it shows on AMD, Intel and NVIDIA
      cards alike, and counts the shared memory that integrated graphics work in.

  Pairing: the helper obeys only a wallpaper you paired with it. In the wallpaper, SYSTEM > YORHA HELPER >
  PAIR shows a six-digit code and the helper opens a box asking for it; type the code there once. Websites
  cannot pair, because they never see the code. The pairing key is kept in one small file,
  %LOCALAPPDATA%\YoRHa Helper\keys.txt (-Forget or -Uninstall deletes it).

  Its text box and pairing box open on top but never take the keyboard by themselves: click one to type in
  it. So no page can make one pop up and catch keys you are typing elsewhere. (The file window is Windows'
  own and may come to the front, but it only ever gives back a file that exists.) The headings and buttons
  are the helper's own words, never a page's. Each window runs on a thread of its own (version 5), so while
  one is open the music buttons and shortcuts still work, and a website that opens the pairing box cannot
  hold the helper up. At most one window of each kind is open at a time, and a window closes as soon as the
  page that asked for it goes away.

  Note: Wallpaper Engine keeps one shared storage for all web wallpapers, so another wallpaper you install
  could read this wallpaper's pairing key. With it, a page can still only do what the wallpaper does: press
  media keys, open the text box, open (at most one a second), rename, move or remove shortcuts from your
  list, and read the PC stats. -Forget cancels every key at once.

  Privacy: it listens on 127.0.0.1:47823, which only programs on this PC can reach. It keeps no log. The only
  time it connects to the internet is when you add a website (or press AUTO ICON on one): it then asks that
  one site for its icon, and nothing else. It writes in %LOCALAPPDATA%\YoRHa Helper: keys.txt (the pairing
  key), shortcuts.txt (the name and location of each shortcut you added) and icons\ (one small picture per
  shortcut that has a website or custom icon). No install and no admin rights are needed.

  Usage (or double-click the .cmd files next to this script):
    YoRHaHelper.ps1              run it (closing the window stops it)
    YoRHaHelper.ps1 -Install     also start it with Windows (adds a shortcut to your Startup folder)
    YoRHaHelper.ps1 -Uninstall   remove that shortcut, the pairing key and the shortcut list, and stop it
    YoRHaHelper.ps1 -Forget      forget every paired wallpaper (each one asks to pair again)
    YoRHaHelper.ps1 -Stop        stop the running helper
    YoRHaHelper.ps1 -DryRun      testing: show what it would do instead of pressing keys or opening programs
    YoRHaHelper.ps1 -Startup     start it hidden and close this window (the Startup shortcut uses this)
#>
param(
  [int]$Port = 47823,
  [switch]$Install,
  [switch]$Uninstall,
  [switch]$Forget,
  [switch]$Stop,
  [switch]$DryRun,
  [switch]$Startup
)

$ErrorActionPreference = 'Stop'
$App = 'YoRHa Helper'
$Version = 8
$Self = $MyInvocation.MyCommand.Path
$Shortcut = Join-Path ([Environment]::GetFolderPath('Startup')) 'YoRHa Helper.lnk'
$KeyDir = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'YoRHa Helper'
$KeyFile = Join-Path $KeyDir 'keys.txt'
$MaxKeys = 8
$AppsFile = Join-Path $KeyDir 'shortcuts.txt'
$IconDir = Join-Path $KeyDir 'icons'
$MaxApps = 24

function Send-Quit {
  try {
    Invoke-WebRequest -UseBasicParsing -Method Post -Uri "http://127.0.0.1:$Port/yorha/quit" -TimeoutSec 3 | Out-Null
    Write-Host "[OK] Stopped the running $App."
  } catch {
    Write-Host "[INFO] $App was not running."
  }
}

function Remove-Keys {
  if (Test-Path -LiteralPath $KeyFile) {
    Remove-Item -LiteralPath $KeyFile -Force
    Write-Host '[OK] Forgot every paired wallpaper.'
  } else {
    Write-Host '[INFO] No wallpaper was paired.'
  }
}

function Remove-HelperData {
  if (Test-Path -LiteralPath $KeyDir) {
    Remove-Item -LiteralPath $KeyDir -Recurse -Force
    Write-Host '[OK] Removed the pairing key and the shortcut list.'
  } else {
    Write-Host '[INFO] No pairing key or shortcut list was saved.'
  }
}

# Windows sign-in (the Startup shortcut, which opens minimized) and Start-YoRHaHelper.cmd: start a hidden copy and
# close this window at once. A copy asked for with a hidden window from the start gets a console nobody sees, while
# a window that hides itself after starting (-WindowStyle Hidden) is not hidden by every terminal: with Windows
# Terminal as the default terminal it stayed on screen. Same command as -Install's own start; nothing else runs here.
if ($Startup) {
  $psExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
  Start-Process -WindowStyle Hidden -FilePath $psExe -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $Self + '" -Port ' + $Port)
  exit 0
}

if ($Stop) { Send-Quit; exit 0 }

if ($Forget) {
  Send-Quit
  Remove-Keys
  Write-Host '[INFO] Start the helper again, then press PAIR in the wallpaper (SYSTEM > YORHA HELPER).'
  exit 0
}

if ($Uninstall) {
  if (Test-Path -LiteralPath $Shortcut) { Remove-Item -LiteralPath $Shortcut -Force; Write-Host "[OK] Removed the Startup shortcut." }
  else { Write-Host "[INFO] No Startup shortcut was found." }
  Send-Quit
  Remove-HelperData
  exit 0
}

if ($Install) {
  $shell = New-Object -ComObject WScript.Shell
  $lnk = $shell.CreateShortcut($Shortcut)
  $lnk.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
  # -Startup starts a hidden copy and closes at once; minimized, so that short-lived window never pops up in front.
  $lnk.Arguments = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $Self + '" -Startup'
  $lnk.WindowStyle = 7
  $lnk.WorkingDirectory = Split-Path -Parent $Self
  $lnk.Description = 'Music buttons, keyboard typing, program shortcuts and PC stats for the YoRHa Terminal wallpaper'
  $lnk.Save()
  Write-Host "[OK] $App will start with Windows (shortcut: $Shortcut)."
  # A running older copy holds the port; stop it so the new one can start.
  Send-Quit
  Start-Sleep -Milliseconds 500
  Start-Process -WindowStyle Hidden -FilePath $lnk.TargetPath -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $Self + '"')
  Write-Host "[OK] Started it in the background."
  exit 0
}

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
# Written in C# so each window can run on a thread of its own (PowerShell code cannot run on a thread without a
# runspace). The request loop below stays on the main thread and only starts windows and reads their results.
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;

public static class YoRHaHelperNative {
  [DllImport("user32.dll")] private static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  public static void Tap(byte vk) {
    keybd_event(vk, 0, 1, UIntPtr.Zero); // KEYEVENTF_EXTENDEDKEY
    keybd_event(vk, 0, 3, UIntPtr.Zero); // KEYEVENTF_EXTENDEDKEY | KEYEVENTF_KEYUP
  }
  private delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] private static extern bool EnumThreadWindows(uint thread, EnumProc cb, IntPtr l);
  [DllImport("kernel32.dll")] private static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] private static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] private static extern bool IsWindowEnabled(IntPtr h);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n);
  [DllImport("user32.dll")] private static extern bool PostMessage(IntPtr hwnd, uint msg, IntPtr w, IntPtr l);
  // Closes the dialog windows of the calling thread: a forgotten file window, or a message box it opened over
  // itself (that one first: a dialog under a message box is disabled until the box closes). Each file window
  // runs on a thread of its own, so this never touches another window. False when there is none yet.
  // (Not GetLastActivePopup: a dialog that was never clicked was never active, so it would find nothing.)
  public static bool CloseThreadDialogs() {
    List<IntPtr> found = new List<IntPtr>();
    EnumThreadWindows(GetCurrentThreadId(), delegate(IntPtr h, IntPtr l) {
      System.Text.StringBuilder cls = new System.Text.StringBuilder(64);
      GetClassName(h, cls, 64);
      if (cls.ToString() == "#32770" && IsWindowVisible(h) && IsWindowEnabled(h)) found.Add(h);
      return true;
    }, IntPtr.Zero);
    foreach (IntPtr h in found) PostMessage(h, 0x0010, IntPtr.Zero, IntPtr.Zero); // WM_CLOSE
    return found.Count > 0;
  }
}

public static class YoRHaHelperHttp {
  // Where a request's headers end: the index just past the blank line, or -1 while it has not arrived.
  public static int HeadEnd(byte[] b, int len) {
    for (int i = 1; i < len; i++) {
      if (b[i] != 10) continue;
      if (b[i - 1] == 10) return i + 1;
      if (i >= 3 && b[i - 1] == 13 && b[i - 2] == 10 && b[i - 3] == 13) return i + 1;
    }
    return -1;
  }

  // Waits up to micro microseconds for any of the sockets to be readable (data, a new connection on the
  // listener, or a hang-up) and returns their indexes in socks. Done here because PowerShell may hand
  // Socket.Select wrapped objects it cannot use.
  public static int[] Ready(Socket[] socks, int micro) {
    List<Socket> l = new List<Socket>(socks);
    Socket.Select(l, null, null, micro);
    List<int> r = new List<int>();
    for (int i = 0; i < socks.Length; i++) {
      for (int j = 0; j < l.Count; j++) {
        if (object.ReferenceEquals(socks[i], l[j])) { r.Add(i); break; }
      }
    }
    return r.ToArray();
  }
}

// The icon Windows shows for a file, as a small PNG for the wallpaper's APPS tiles.
public static class YoRHaHelperIcon {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
  private struct SHFILEINFO {
    public IntPtr hIcon;
    public int iIcon;
    public uint dwAttributes;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string szDisplayName;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 80)] public string szTypeName;
  }
  [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
  private static extern IntPtr SHGetFileInfo(string path, uint attributes, ref SHFILEINFO info, uint size, uint flags);
  [DllImport("user32.dll")] private static extern bool DestroyIcon(IntPtr h);
  public static string Png(string path) {
    SHFILEINFO fi = new SHFILEINFO();
    IntPtr r = SHGetFileInfo(path, 0, ref fi, (uint)Marshal.SizeOf(fi), 0x100); // SHGFI_ICON, large (32 px)
    return ToPng(r, fi);
  }

  // The icon Windows shows for a kind of file (".url": the default browser's), with no file to look at.
  public static string PngForType(string ext) {
    SHFILEINFO fi = new SHFILEINFO();
    IntPtr r = SHGetFileInfo(ext, 0x80, ref fi, (uint)Marshal.SizeOf(fi), 0x110); // SHGFI_ICON | SHGFI_USEFILEATTRIBUTES
    return ToPng(r, fi);
  }

  // A picture (PNG, JPEG, GIF, BMP or ICO bytes) fitted into a 32 x 32 PNG with transparent edges, or null.
  // maxPixels: a small file can still declare a huge picture (a few KB of zeros can say 16000 x 16000), so its
  // size is read from the header first and a bigger one is refused before it is decoded.
  public static byte[] FitBytes(byte[] data, long maxPixels) {
    if (data == null || data.Length < 4) return null;
    if (data[0] == 0 && data[1] == 0 && data[2] == 1 && data[3] == 0) {
      try {
        using (System.IO.MemoryStream ms = new System.IO.MemoryStream(data))
        using (System.Drawing.Icon ico = new System.Drawing.Icon(ms, 48, 48))
        using (System.Drawing.Bitmap b = ico.ToBitmap()) return Fit(b);
      } catch (Exception) { } // an icon with only PNG frames: try it as a picture below
    }
    try {
      using (System.IO.MemoryStream ms = new System.IO.MemoryStream(data))
      using (System.Drawing.Image img = System.Drawing.Image.FromStream(ms, false, false)) {
        if ((long)img.Width * img.Height > maxPixels) return null;
        return Fit(img);
      }
    } catch (Exception) {
      return null;
    }
  }

  private static byte[] Fit(System.Drawing.Image src) {
    if (src.Width < 1 || src.Height < 1) return null;
    using (System.Drawing.Bitmap bmp = new System.Drawing.Bitmap(32, 32, System.Drawing.Imaging.PixelFormat.Format32bppArgb))
    using (System.Drawing.Graphics g = System.Drawing.Graphics.FromImage(bmp)) {
      g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
      g.PixelOffsetMode = System.Drawing.Drawing2D.PixelOffsetMode.HighQuality;
      g.CompositingQuality = System.Drawing.Drawing2D.CompositingQuality.HighQuality;
      double k = Math.Min(32.0 / src.Width, 32.0 / src.Height);
      int w = Math.Max(1, (int)Math.Round(src.Width * k));
      int h = Math.Max(1, (int)Math.Round(src.Height * k));
      g.DrawImage(src, (32 - w) / 2, (32 - h) / 2, w, h);
      using (System.IO.MemoryStream ms = new System.IO.MemoryStream()) {
        bmp.Save(ms, System.Drawing.Imaging.ImageFormat.Png);
        return ms.ToArray();
      }
    }
  }

  // Your own icon (version 8): a picture, an .ico, or the icon of a program or shortcut you chose in the helper's
  // file window, saved as dst. False when it could not be read.
  // Runs on the request loop, so a file on a network share (which may hang for the network timeout) is refused,
  // and pictures are limited to 8 MB and 30 megapixels.
  public static bool SaveFrom(string src, string dst) {
    if (src.StartsWith("\\\\")) return false;
    byte[] png = null;
    string ext = System.IO.Path.GetExtension(src).ToLowerInvariant();
    if (ext == ".exe" || ext == ".lnk" || ext == ".url" || ext == ".appref-ms") {
      string b64 = Png(src);
      if (b64.Length > 0) png = FitBytes(Convert.FromBase64String(b64), 1024 * 1024);
    } else {
      System.IO.FileInfo f = new System.IO.FileInfo(src);
      if (!f.Exists || f.Length > 8 * 1024 * 1024) return false;
      png = FitBytes(System.IO.File.ReadAllBytes(src), 30L * 1000 * 1000);
    }
    if (png == null) return false;
    YoRHaHelperFavicon.Cancel(dst); // a website icon still on its way must not replace the one chosen now
    return Write(dst, png, -1);
  }

  private static readonly object writeGate = new object();

  // Removes a shortcut's own picture, and stops a website icon still being fetched for it from landing later.
  public static void Delete(string dst) {
    YoRHaHelperFavicon.Cancel(dst);
    lock (writeGate) {
      if (System.IO.File.Exists(dst)) System.IO.File.Delete(dst);
    }
  }

  // Written next to its place first (under a name of its own), so the list never reads half a picture. gen >= 0:
  // a fetched website icon, written only if it is still the one wanted (YoRHaHelperFavicon.Current).
  public static bool Write(string dst, byte[] png, int gen) {
    lock (writeGate) {
      if (gen >= 0 && !YoRHaHelperFavicon.Current(dst, gen)) return false;
      System.IO.Directory.CreateDirectory(System.IO.Path.GetDirectoryName(dst));
      string tmp = dst + "." + Guid.NewGuid().ToString("N") + ".tmp";
      try {
        System.IO.File.WriteAllBytes(tmp, png);
        if (System.IO.File.Exists(dst)) System.IO.File.Delete(dst);
        System.IO.File.Move(tmp, dst);
      } finally {
        try { if (System.IO.File.Exists(tmp)) System.IO.File.Delete(tmp); } catch (Exception) { }
      }
      return true;
    }
  }

  private static string ToPng(IntPtr r, SHFILEINFO fi) {
    if (r == IntPtr.Zero || fi.hIcon == IntPtr.Zero) return "";
    try {
      using (System.Drawing.Icon ico = System.Drawing.Icon.FromHandle(fi.hIcon))
      using (System.Drawing.Bitmap bmp = ico.ToBitmap())
      using (System.IO.MemoryStream ms = new System.IO.MemoryStream()) {
        bmp.Save(ms, System.Drawing.Imaging.ImageFormat.Png);
        return Convert.ToBase64String(ms.ToArray());
      }
    } catch (Exception) {
      return "";
    } finally {
      DestroyIcon(fi.hIcon);
    }
  }
}

// A website's icon (version 8), fetched on a thread of its own and only when a website is added or AUTO ICON is
// pressed. It asks that one site for its start page, takes the icons named there (<link rel="icon">,
// apple-touch-icon) and falls back to /favicon.ico. Nothing else is asked for, and nothing beyond what any
// browser sends to open the page. Pages are read up to 512 KB and pictures up to 1 MB (4 megapixels); SVG icons
// are skipped; one fetch gives up after 30 s in all. A site on the internet cannot send it to this PC or the local
// network (by a redirect or an icon link): those addresses are followed only for a site you added there yourself.
public static class YoRHaHelperFavicon {
  private static readonly object gate = new object();
  private static readonly Dictionary<string, int> gens = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
  private static readonly TimeSpan RegexTime = TimeSpan.FromSeconds(2);
  private static readonly Regex LinkRe = new Regex("<link\\b[^>]*>", RegexOptions.IgnoreCase, RegexTime);
  private static readonly Regex AttrRe = new Regex("([a-zA-Z:-]+)\\s*=\\s*(?:\"([^\"]*)\"|'([^']*)'|([^\\s>]+))", RegexOptions.None, RegexTime);
  private static readonly Regex SizeRe = new Regex("(\\d{1,5})\\s*[xX]\\s*(\\d{1,5})", RegexOptions.None, RegexTime);
  private const long MaxPixels = 4L * 1000 * 1000;

  static YoRHaHelperFavicon() {
    // Windows PowerShell 5.1 may offer only old TLS versions, which most sites refuse; when Windows chooses the
    // versions itself (SystemDefault), it is left to Windows.
    try {
      if (ServicePointManager.SecurityProtocol != 0) ServicePointManager.SecurityProtocol |= SecurityProtocolType.Tls12;
    } catch (Exception) { }
  }

  // Each request for a shortcut's icon gets a number; only the latest may write it, and Cancel (a chosen icon,
  // AUTO ICON on a file, the shortcut removed) makes every fetch still running for it stale.
  public static void Cancel(string dst) {
    lock (gate) {
      int g;
      gens.TryGetValue(dst, out g);
      gens[dst] = g + 1;
    }
  }

  public static bool Current(string dst, int gen) {
    lock (gate) {
      int g;
      return gens.TryGetValue(dst, out g) && g == gen;
    }
  }

  public static void Start(string url, string dst) {
    int gen;
    lock (gate) {
      int g;
      gens.TryGetValue(dst, out g);
      gen = g + 1;
      gens[dst] = gen;
    }
    Thread t = new Thread(delegate() {
      try { Fetch(new Uri(url), dst, gen, DateTime.UtcNow.AddSeconds(30)); } catch (Exception) { }
    });
    t.IsBackground = true;
    t.Name = "YoRHa Helper website icon";
    t.Start();
  }

  private static bool Web(Uri u) { return u.Scheme == Uri.UriSchemeHttp || u.Scheme == Uri.UriSchemeHttps; }

  // This PC or the local network, by name or address. (A public name that resolves to a local address is not
  // caught here; the page itself is one you chose.)
  private static bool Local(Uri u) {
    string h = u.Host.ToLowerInvariant().Trim('[', ']');
    IPAddress ip;
    if (!IPAddress.TryParse(h, out ip)) {
      // a name: localhost, mDNS (.local) and one-word names on the local network
      return h == "localhost" || h.EndsWith(".localhost") || h.EndsWith(".local") || h.IndexOf('.') < 0;
    }
    if (IPAddress.IsLoopback(ip)) return true;
    byte[] b = ip.GetAddressBytes();
    if (b.Length == 4) {
      return b[0] == 10 || b[0] == 127 || b[0] == 0 || (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
        (b[0] == 192 && b[1] == 168) || (b[0] == 169 && b[1] == 254) || (b[0] == 100 && b[1] >= 64 && b[1] <= 127);
    }
    return ip.IsIPv6LinkLocal || ip.IsIPv6SiteLocal || (b[0] & 0xFE) == 0xFC || ip.Equals(IPAddress.IPv6Any);
  }

  // The body of u, or null. whole: a body longer than max is no use (a picture); otherwise its start is kept.
  // Redirects are followed here (at most 5), so each step can be checked: http or https, and not local unless
  // the site itself is (localOk).
  private static byte[] Get(Uri u, int max, bool whole, bool localOk, DateTime end, out Uri final, out string type) {
    final = u;
    type = "";
    for (int hop = 0; hop <= 5; hop++) {
      if (!Web(u) || (!localOk && Local(u)) || DateTime.UtcNow > end) return null;
      HttpWebRequest rq = (HttpWebRequest)WebRequest.Create(u);
      rq.Timeout = 8000;
      rq.ReadWriteTimeout = 8000;
      rq.AllowAutoRedirect = false;
      rq.UserAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) YoRHaHelper";
      rq.Accept = "text/html,image/*,*/*;q=0.8";
      rq.AutomaticDecompression = DecompressionMethods.GZip | DecompressionMethods.Deflate;
      HttpWebResponse rs;
      try {
        rs = (HttpWebResponse)rq.GetResponse();
      } catch (WebException e) {
        rs = e.Response as HttpWebResponse; // 3xx and 4xx land here
        if (rs == null) throw;
      }
      using (rs) {
        int code = (int)rs.StatusCode;
        if (code >= 300 && code < 400) {
          string loc = rs.Headers["Location"];
          Uri next;
          if (string.IsNullOrEmpty(loc) || !Uri.TryCreate(u, loc, out next)) return null;
          u = next;
          continue;
        }
        if (code >= 400) return null;
        final = u;
        type = (rs.ContentType ?? "").ToLowerInvariant();
        using (Stream s = rs.GetResponseStream())
        using (MemoryStream ms = new MemoryStream()) {
          byte[] buf = new byte[16384];
          int n;
          while ((n = s.Read(buf, 0, buf.Length)) > 0) {
            if (DateTime.UtcNow > end) return null; // a server that trickles its answer
            if (ms.Length + n > max) {
              if (whole) return null;
              ms.Write(buf, 0, (int)(max - ms.Length));
              break;
            }
            ms.Write(buf, 0, n);
          }
          return ms.ToArray();
        }
      }
    }
    return null;
  }

  private static void Fetch(Uri page, string dst, int gen, DateTime end) {
    bool localOk = Local(page);
    Uri at;
    string type;
    byte[] html = null;
    try { html = Get(page, 512 * 1024, false, localOk, end, out at, out type); } catch (Exception) { at = page; type = ""; }
    // The address is a picture itself.
    try {
      if (html != null && type.StartsWith("image/") && Save(YoRHaHelperIcon.FitBytes(html, MaxPixels), dst, gen)) return;
    } catch (Exception) { }

    List<KeyValuePair<int, Uri>> found = new List<KeyValuePair<int, Uri>>();
    if (html != null && type.Contains("html")) {
      string text = System.Text.Encoding.UTF8.GetString(html);
      MatchCollection links;
      try {
        links = LinkRe.Matches(text);
        int count = links.Count; // runs the search now, inside the time limit
      } catch (RegexMatchTimeoutException) {
        links = null;
      }
      if (links != null) {
        foreach (Match m in links) {
          try {
            Dictionary<string, string> a = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            foreach (Match p in AttrRe.Matches(m.Value)) {
              string v = p.Groups[2].Success ? p.Groups[2].Value : p.Groups[3].Success ? p.Groups[3].Value : p.Groups[4].Value;
              a[p.Groups[1].Value] = WebUtility.HtmlDecode(v).Trim();
            }
            string rel, href, t, sizes;
            if (!a.TryGetValue("rel", out rel) || !a.TryGetValue("href", out href) || href.Length == 0) continue;
            rel = " " + rel.ToLowerInvariant() + " ";
            bool touch = rel.Contains("apple-touch-icon");
            if (!touch && !rel.Contains(" icon ")) continue; // "icon", "shortcut icon"; not "mask-icon" (one colour)
            if (a.TryGetValue("type", out t) && t.ToLowerInvariant().Contains("svg")) continue;
            Uri u;
            if (!Uri.TryCreate(at, href, out u) || !Web(u) || u.AbsolutePath.ToLowerInvariant().EndsWith(".svg")) continue;
            int size = touch ? 180 : 16;
            if (a.TryGetValue("sizes", out sizes)) {
              foreach (Match s in SizeRe.Matches(sizes)) {
                int w;
                if (int.TryParse(s.Groups[1].Value, out w)) size = Math.Max(size, w);
              }
            }
            found.Add(new KeyValuePair<int, Uri>(Math.Min(size, 256), u));
          } catch (Exception) { } // one odd <link> never ends the search
        }
      }
    }
    // Bigger first (it is scaled down to 32 px), the page's own order otherwise; /favicon.ico last.
    List<Uri> tries = new List<Uri>();
    for (int i = 0; i < found.Count; i++) {
      int best = i;
      for (int j = i + 1; j < found.Count; j++) if (found[j].Key > found[best].Key) best = j;
      KeyValuePair<int, Uri> x = found[best];
      found.RemoveAt(best);
      found.Insert(i, x);
      if (!tries.Contains(x.Value)) tries.Add(x.Value);
    }
    foreach (Uri root in new Uri[] { at, page }) {
      Uri ico = new Uri(root, "/favicon.ico");
      if (!tries.Contains(ico)) tries.Add(ico);
    }
    int left = 6;
    foreach (Uri u in tries) {
      if (left-- <= 0 || DateTime.UtcNow > end || !Current(dst, gen)) return;
      try {
        Uri f;
        string ty;
        if (Save(YoRHaHelperIcon.FitBytes(Get(u, 1024 * 1024, true, localOk, end, out f, out ty), MaxPixels), dst, gen)) return;
      } catch (Exception) { }
    }
  }

  // True when the icon is settled (written, or no longer wanted); false to try the next candidate.
  private static bool Save(byte[] png, string dst, int gen) {
    if (png == null) return false;
    if (!Current(dst, gen)) return true;
    YoRHaHelperIcon.Write(dst, png, gen);
    return true;
  }
}

// One open window. Its thread fills Ok and Text, then sets Done; the request loop reads them after Done.
public sealed class YoRHaHelperJob {
  private volatile bool done;
  private volatile bool cancelled;
  private bool ok;
  private string text;
  private string text2;
  public bool Done { get { return done; } }
  public bool Cancelled { get { return cancelled; } }
  public bool Ok { get { return done && ok; } }
  public string Text { get { return done ? text : null; } }
  // The second field of a box that has one (ADD WEBSITE's name), else null.
  public string Text2 { get { return done ? text2 : null; } }
  // Asks the window to close as if CANCEL was pressed (the page hung up). It closes within a quarter second.
  public void Cancel() { cancelled = true; }
  internal void Finish(bool ok, string text) { Finish(ok, text, null); }
  internal void Finish(bool ok, string text, string text2) {
    this.ok = ok;
    this.text = text;
    this.text2 = text2;
    done = true;
  }
}

public static class YoRHaHelperUi {
  // An error inside a window must end that window (its thread reports CANCEL), never show the .NET error box.
  public static void Init() {
    try { Application.SetUnhandledExceptionMode(UnhandledExceptionMode.ThrowException, false); } catch (Exception) { }
  }

  // A window that comes up on top without taking the keyboard: you click it to type. It is shown modeless
  // (Application.Run), because a modal ShowDialog activates the window whenever Windows lets it, for example
  // while you are typing in another helper window. "On top" is set as a window style here rather than with the
  // TopMost property, which makes WinForms focus the window as it is shown.
  private sealed class QuietForm : Form {
    protected override bool ShowWithoutActivation { get { return true; } }
    protected override CreateParams CreateParams {
      get {
        CreateParams cp = base.CreateParams;
        cp.ExStyle |= 0x00000008; // WS_EX_TOPMOST
        return cp;
      }
    }
  }

  private static void Start(ThreadStart body) {
    Thread t = new Thread(body);
    t.SetApartmentState(ApartmentState.STA);
    t.IsBackground = true;
    t.Name = "YoRHa Helper window";
    t.Start();
  }

  private static void ThreadInit() {
    try { Application.SetUnhandledExceptionMode(UnhandledExceptionMode.ThrowException); } catch (Exception) { }
  }

  // The text box (and the pairing box), in the wallpaper's colours. note adds a wrapped paragraph above the
  // field; seconds is how long a forgotten box stays open. Ok is false when it was cancelled or left alone.
  public static YoRHaHelperJob Ask(string prompt, string text, int max, string okText, string cancelText,
      string title, string note, int seconds) {
    return Ask(prompt, text, max, okText, cancelText, title, note, seconds, null, 0);
  }

  // With label2: a second, labelled field under the first (version 8: ADD WEBSITE's optional name), in Text2.
  public static YoRHaHelperJob Ask(string prompt, string text, int max, string okText, string cancelText,
      string title, string note, int seconds, string label2, int max2) {
    YoRHaHelperJob job = new YoRHaHelperJob();
    Start(delegate { RunAsk(job, prompt, text, max, okText, cancelText, title, note, seconds, label2, max2); });
    return job;
  }

  private static Button MakeButton(Form f, string label, int x, int y, bool filled, Color ink, Color paper) {
    Button b = new Button();
    b.Text = label;
    b.FlatStyle = FlatStyle.Flat;
    b.FlatAppearance.BorderColor = ink;
    b.BackColor = filled ? ink : paper;
    b.ForeColor = filled ? paper : ink;
    b.Location = new Point(x, y);
    b.Size = new Size(130, 36);
    f.Controls.Add(b);
    return b;
  }

  private static void RunAsk(YoRHaHelperJob job, string prompt, string text, int max, string okText,
      string cancelText, string title, string note, int seconds, string label2, int max2) {
    bool ok = false;
    string typed = null;
    string typed2 = null;
    QuietForm f = null;
    System.Windows.Forms.Timer timer = null;
    try {
      ThreadInit();
      Color ink = Color.FromArgb(78, 75, 66);
      Color paper = Color.FromArgb(218, 212, 187);
      Color field = Color.FromArgb(236, 232, 214);
      f = new QuietForm();
      f.Text = string.IsNullOrEmpty(title) ? "YoRHa Terminal" : title;
      f.FormBorderStyle = FormBorderStyle.FixedDialog;
      f.MaximizeBox = false;
      f.MinimizeBox = false;
      f.StartPosition = FormStartPosition.CenterScreen;
      f.BackColor = paper;
      f.ForeColor = ink;
      f.Font = new Font("Bahnschrift", 10);
      int extra = string.IsNullOrEmpty(note) ? 0 : 66;
      int extra2 = string.IsNullOrEmpty(label2) ? 0 : 74;
      f.ClientSize = new Size(600, 168 + extra + extra2);
      f.KeyPreview = true;

      Label bar = new Label();
      bar.BackColor = Color.FromArgb(186, 181, 160);
      bar.Location = new Point(0, 0);
      bar.Size = new Size(600, 34);
      bar.Padding = new Padding(14, 0, 0, 0);
      bar.TextAlign = ContentAlignment.MiddleLeft;
      bar.AutoEllipsis = true;
      bar.Text = (char)0x25A0 + "   " + prompt;
      f.Controls.Add(bar);

      if (extra > 0) {
        Label lbl = new Label();
        lbl.Location = new Point(20, 44);
        lbl.Size = new Size(560, 60);
        lbl.Text = note;
        f.Controls.Add(lbl);
      }

      // max 0: no field at all, only the note and the two buttons (version 8: confirming NO WINDOW).
      TextBox tb = null;
      if (max > 0) {
        tb = new TextBox();
        tb.Location = new Point(20, 52 + extra);
        tb.Size = new Size(560, 34);
        tb.Font = new Font("Bahnschrift", 15);
        tb.BorderStyle = BorderStyle.FixedSingle;
        tb.BackColor = field;
        tb.ForeColor = ink;
        tb.MaxLength = Math.Min(2048, max); // 2048: a website address; the text box asks for at most 200
        tb.Text = text ?? "";
        f.Controls.Add(tb);
      }

      TextBox tb2 = null;
      if (extra2 > 0) {
        Label lbl2 = new Label();
        lbl2.Location = new Point(20, 98 + extra);
        lbl2.Size = new Size(560, 20);
        lbl2.AutoEllipsis = true;
        lbl2.Text = label2;
        f.Controls.Add(lbl2);
        tb2 = new TextBox();
        tb2.Location = new Point(20, 120 + extra);
        tb2.Size = new Size(560, 34);
        tb2.Font = new Font("Bahnschrift", 15);
        tb2.BorderStyle = BorderStyle.FixedSingle;
        tb2.BackColor = field;
        tb2.ForeColor = ink;
        tb2.MaxLength = Math.Max(1, Math.Min(200, max2));
        f.Controls.Add(tb2);
      }

      Button okButton = MakeButton(f, okText, 310, 112 + extra + extra2, true, ink, paper);
      Button cancelButton = MakeButton(f, cancelText, 450, 112 + extra + extra2, false, ink, paper);
      if (tb != null) f.AcceptButton = okButton; // Enter (a confirmation needs a click on its button)
      f.CancelButton = cancelButton; // Esc

      // A forgotten box closes itself after the given time, and at once when the page hangs up. The box never
      // takes the keyboard by itself: it comes up on top, and you click it to type. So a page that opens it
      // (the pairing box can be opened by any website, the text box by any page holding the key) cannot catch
      // keys you are typing into another window.
      QuietForm form = f;
      bool accepted = false;
      string result = null;
      string result2 = null;
      TextBox first = tb;
      TextBox second = tb2;
      okButton.Click += delegate(object s, EventArgs e) {
        result = first != null ? first.Text : ""; // read before Close: a closed modeless form is disposed
        if (second != null) result2 = second.Text;
        accepted = true;
        form.Close();
      };
      cancelButton.Click += delegate(object s, EventArgs e) { form.Close(); };
      int limit = Math.Max(10, seconds) * 1000;
      Stopwatch shown = new Stopwatch();
      timer = new System.Windows.Forms.Timer();
      timer.Interval = 250;
      System.Windows.Forms.Timer tick = timer;
      timer.Tick += delegate(object s, EventArgs e) {
        try {
          if (job.Cancelled || (shown.IsRunning && shown.ElapsedMilliseconds >= limit)) {
            tick.Stop();
            form.Close();
          }
        } catch (Exception) { }
      };
      f.Shown += delegate(object s, EventArgs e) { shown.Start(); };
      // Focus the field only once you click the box (focusing it earlier would activate the window).
      bool focused = false;
      f.Activated += delegate(object s, EventArgs e) {
        if (focused) return;
        focused = true;
        try {
          if (first != null) {
            first.Focus();
            first.SelectionStart = first.Text.Length;
          } else {
            cancelButton.Focus();
          }
        } catch (Exception) { }
      };
      timer.Start();
      Application.Run(f);
      if (accepted && result != null) {
        ok = true;
        typed = result;
        typed2 = result2;
      }
    } catch (Exception) {
      ok = false;
      typed = null;
      typed2 = null;
    } finally {
      try { if (timer != null) { timer.Stop(); timer.Dispose(); } } catch (Exception) { }
      try { if (f != null) f.Dispose(); } catch (Exception) { }
      job.Finish(ok, typed, typed2);
    }
  }

  // The Windows file window, on top of everything. Text is the chosen path. It does not follow shortcuts, so a
  // .lnk keeps its own arguments and start folder. Left open, it closes itself after the given time (and at once
  // when the page hangs up): it closes whatever is on top (the file window, or a message box it opened first),
  // then tries again every two seconds until the window is gone.
  public static YoRHaHelperJob Pick(string title, string filter, string folder, int seconds) {
    YoRHaHelperJob job = new YoRHaHelperJob();
    Start(delegate { RunPick(job, title, filter, folder, seconds); });
    return job;
  }

  private static void RunPick(YoRHaHelperJob job, string title, string filter, string folder, int seconds) {
    bool ok = false;
    string file = null;
    QuietForm owner = null;
    OpenFileDialog dlg = null;
    System.Windows.Forms.Timer timer = null;
    try {
      ThreadInit();
      owner = new QuietForm();
      owner.ShowInTaskbar = false;
      owner.FormBorderStyle = FormBorderStyle.None;
      owner.StartPosition = FormStartPosition.CenterScreen;
      owner.Size = new Size(1, 1);
      owner.Opacity = 0;
      // Shown on top but without taking the keyboard (no Alt tap): you click it to use it, so keys typed into
      // another window can never land in its file name box.
      owner.Show();
      dlg = new OpenFileDialog();
      dlg.Title = title;
      dlg.Filter = filter;
      dlg.DereferenceLinks = false;
      dlg.CheckFileExists = true;
      dlg.Multiselect = false;
      dlg.RestoreDirectory = true;
      dlg.InitialDirectory = folder;
      int limit = Math.Max(10, seconds) * 1000;
      long nextClose = 0;
      Stopwatch sw = Stopwatch.StartNew();
      timer = new System.Windows.Forms.Timer();
      timer.Interval = 250;
      timer.Tick += delegate(object s, EventArgs e) {
        try {
          long now = sw.ElapsedMilliseconds;
          if ((job.Cancelled || now >= limit) && now >= nextClose) {
            if (YoRHaHelperNative.CloseThreadDialogs()) nextClose = now + 2000;
          }
        } catch (Exception) { }
      };
      timer.Start();
      DialogResult r = dlg.ShowDialog(owner);
      if (r == DialogResult.OK && !string.IsNullOrEmpty(dlg.FileName)) {
        ok = true;
        file = dlg.FileName;
      }
    } catch (Exception) {
      ok = false;
      file = null;
    } finally {
      try { if (timer != null) { timer.Stop(); timer.Dispose(); } } catch (Exception) { }
      try { if (owner != null) { owner.Close(); owner.Dispose(); } } catch (Exception) { }
      try { if (dlg != null) dlg.Dispose(); } catch (Exception) { }
      job.Finish(ok, file);
    }
  }
}
'@
[System.Windows.Forms.Application]::EnableVisualStyles()
[YoRHaHelperUi]::Init()

# Windows virtual-key codes for the media keys.
$Keys = @{
  'playpause' = 0xB3; 'next' = 0xB0; 'prev' = 0xB1; 'stop' = 0xB2
  'volup' = 0xAF; 'voldown' = 0xAE; 'mute' = 0xAD
}

# ---------- pairing keys ----------

$Paired = New-Object System.Collections.Generic.List[string]
if (Test-Path -LiteralPath $KeyFile) {
  foreach ($line in [IO.File]::ReadAllLines($KeyFile)) {
    $k = $line.Trim().ToLowerInvariant()
    if ($k -match '^[0-9a-f]{32}$' -and -not $Paired.Contains($k)) { $Paired.Add($k) }
  }
}

function Test-Key([string]$k) {
  if (-not $k) { return $false }
  return $Paired.Contains($k.Trim().ToLowerInvariant())
}

function New-Key {
  $bytes = New-Object byte[] 16
  $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
  $rng.GetBytes($bytes)
  $rng.Dispose()
  $k = ($bytes | ForEach-Object { $_.ToString('x2') }) -join ''
  $Paired.Add($k)
  while ($Paired.Count -gt $MaxKeys) { $Paired.RemoveAt(0) }
  if (-not (Test-Path -LiteralPath $KeyDir)) { New-Item -ItemType Directory -Path $KeyDir | Out-Null }
  [IO.File]::WriteAllLines($KeyFile, $Paired.ToArray())
  return $k
}

# A page that is not paired may ask to pair at most once every 10 s, and three failed or cancelled
# tries in a row lock pairing for 10 minutes, so no page can keep opening the box.
$PairGate = @{ next = [DateTime]::MinValue; fails = 0; lockUntil = [DateTime]::MinValue }
# The text box: one at a time, with a 2 s gap after each. All gates use UTC so a clock change (daylight
# saving) cannot hold them shut for an hour.
$InputGate = @{ next = [DateTime]::MinValue }

# The pairing box's text is the helper's own, never the caller's, so a website cannot write
# "type 123456" into it. Pages choose only the language. Written as \u escapes to keep this file ASCII.
$PairText = @{
  'en' = @('Type the six-digit code that YoRHa Terminal shows on your desktop (SYSTEM > YORHA HELPER). If a website or anyone else gave you a code, press CANCEL.', 'PAIR', 'CANCEL')
  'de' = @('Gib den sechsstelligen Code ein, den YoRHa Terminal auf deinem Desktop zeigt (SYSTEM > YORHA HELPER). Hat dir eine Website oder jemand anderes einen Code gegeben, dr\u00fccke ABBRECHEN.', 'KOPPELN', 'ABBRECHEN')
  'fr' = @('Tapez le code \u00e0 six chiffres affich\u00e9 par YoRHa Terminal sur votre bureau (SYST\u00c8ME > YORHA HELPER). Si un site web ou quelqu\u0027un d\u0027autre vous a donn\u00e9 un code, appuyez sur ANNULER.', 'ASSOCIER', 'ANNULER')
  'es' = @('Escribe el c\u00f3digo de seis d\u00edgitos que YoRHa Terminal muestra en tu escritorio (SISTEMA > YORHA HELPER). Si una web o cualquier otra persona te dio un c\u00f3digo, pulsa CANCELAR.', 'VINCULAR', 'CANCELAR')
  'pt' = @('Digite o c\u00f3digo de seis d\u00edgitos que o YoRHa Terminal mostra na sua \u00e1rea de trabalho (SISTEMA > YORHA HELPER). Se um site ou outra pessoa lhe deu um c\u00f3digo, clique em CANCELAR.', 'PAREAR', 'CANCELAR')
  'ru' = @('\u0412\u0432\u0435\u0434\u0438\u0442\u0435 \u0448\u0435\u0441\u0442\u0438\u0437\u043d\u0430\u0447\u043d\u044b\u0439 \u043a\u043e\u0434, \u043a\u043e\u0442\u043e\u0440\u044b\u0439 YoRHa Terminal \u043f\u043e\u043a\u0430\u0437\u044b\u0432\u0430\u0435\u0442 \u043d\u0430 \u0440\u0430\u0431\u043e\u0447\u0435\u043c \u0441\u0442\u043e\u043b\u0435 (\u0421\u0418\u0421\u0422\u0415\u041c\u0410 > YORHA HELPER). \u0415\u0441\u043b\u0438 \u043a\u043e\u0434 \u0432\u0430\u043c \u0434\u0430\u043b \u0441\u0430\u0439\u0442 \u0438\u043b\u0438 \u043a\u0442\u043e-\u0442\u043e \u0434\u0440\u0443\u0433\u043e\u0439, \u043d\u0430\u0436\u043c\u0438\u0442\u0435 \u041e\u0422\u041c\u0415\u041d\u0410.', '\u0421\u0412\u042f\u0417\u0410\u0422\u042c', '\u041e\u0422\u041c\u0415\u041d\u0410')
  'ja' = @('YoRHa Terminal \u304c\u30c7\u30b9\u30af\u30c8\u30c3\u30d7\u306b\u8868\u793a\u3057\u3066\u3044\u308b6\u6841\u306e\u30b3\u30fc\u30c9\u3092\u5165\u529b\u3057\u3066\u304f\u3060\u3055\u3044\uff08\u30b7\u30b9\u30c6\u30e0 > YORHA HELPER\uff09\u3002Web\u30b5\u30a4\u30c8\u3084\u4ed6\u306e\u8ab0\u304b\u304b\u3089\u6e21\u3055\u308c\u305f\u30b3\u30fc\u30c9\u306a\u3089\u3001\u30ad\u30e3\u30f3\u30bb\u30eb\u3092\u62bc\u3057\u3066\u304f\u3060\u3055\u3044\u3002', '\u30da\u30a2\u30ea\u30f3\u30b0', '\u30ad\u30e3\u30f3\u30bb\u30eb')
  'ko' = @('YoRHa Terminal\uc774 \ubc14\ud0d5 \ud654\uba74\uc5d0 \ud45c\uc2dc\ud55c 6\uc790\ub9ac \ucf54\ub4dc\ub97c \uc785\ub825\ud558\uc138\uc694(\uc2dc\uc2a4\ud15c > YORHA HELPER). \uc6f9\uc0ac\uc774\ud2b8\ub098 \ub2e4\ub978 \uc0ac\ub78c\uc774 \uc54c\ub824 \uc900 \ucf54\ub4dc\ub77c\uba74 \ucde8\uc18c\ub97c \ub204\ub974\uc138\uc694.', '\ud398\uc5b4\ub9c1', '\ucde8\uc18c')
  'zh' = @('\u8f93\u5165 YoRHa Terminal \u5728\u684c\u9762\u4e0a\u663e\u793a\u7684\u516d\u4f4d\u6570\u4ee3\u7801\uff08\u7cfb\u7edf > YORHA HELPER\uff09\u3002\u5982\u679c\u4ee3\u7801\u6765\u81ea\u7f51\u7ad9\u6216\u5176\u4ed6\u4eba\uff0c\u8bf7\u6309\u201c\u53d6\u6d88\u201d\u3002', '\u914d\u5bf9', '\u53d6\u6d88')
}
function Get-PairText([string]$lang) {
  $t = $PairText[$lang]
  if (-not $t) { $t = $PairText['en'] }
  return @($t | ForEach-Object { [regex]::Unescape($_) })
}

# The text box's heading and buttons are the helper's own words too. Pages choose the editor (kind) and the
# language only: other wallpapers can read this wallpaper's saved pairing key, so a page holding the key must
# not be able to put its own text ("enter your password") into a window that looks like the helper's.
# Order: calendar, weekly schedule, daily orders, apps, title, done, cancel.
$AskText = @{
  'en' = @('CALENDAR', 'WEEKLY SCHEDULE', 'DAILY ORDERS', 'APPS', 'TITLE', 'DONE', 'CANCEL', 'WEBSITE // ADDRESS', 'NAME (OPTIONAL)')
  'de' = @('KALENDER', 'WOCHENPLAN', 'TAGESBEFEHLE', 'APPS', 'TITEL', 'ERLEDIGT', 'ABBRECHEN', 'WEBSEITE // ADRESSE', 'NAME (OPTIONAL)')
  'fr' = @('CALENDRIER', 'PLANNING DE LA SEMAINE', 'ORDRES DU JOUR', 'APPLIS', 'TITRE', 'FAIT', 'ANNULER', 'SITE WEB // ADRESSE', 'NOM (FACULTATIF)')
  'es' = @('CALENDARIO', 'HORARIO SEMANAL', '\u00d3RDENES DIARIAS', 'APPS', 'T\u00cdTULO', 'HECHO', 'CANCELAR', 'SITIO WEB // DIRECCI\u00d3N', 'NOMBRE (OPCIONAL)')
  'pt' = @('CALEND\u00c1RIO', 'AGENDA SEMANAL', 'ORDENS DI\u00c1RIAS', 'APPS', 'T\u00cdTULO', 'FEITO', 'CANCELAR', 'SITE // ENDERE\u00c7O', 'NOME (OPCIONAL)')
  'ru' = @('\u041a\u0410\u041b\u0415\u041d\u0414\u0410\u0420\u042c', '\u0420\u0410\u0421\u041f\u0418\u0421\u0410\u041d\u0418\u0415 \u041d\u0415\u0414\u0415\u041b\u0418', '\u0415\u0416\u0415\u0414\u041d\u0415\u0412\u041d\u042b\u0415 \u041f\u0420\u0418\u041a\u0410\u0417\u042b', '\u041f\u0420\u041e\u0413\u0420\u0410\u041c\u041c\u042b', '\u041d\u0410\u0417\u0412\u0410\u041d\u0418\u0415', '\u0413\u041e\u0422\u041e\u0412\u041e', '\u041e\u0422\u041c\u0415\u041d\u0410', '\u0421\u0410\u0419\u0422 // \u0410\u0414\u0420\u0415\u0421', '\u041d\u0410\u0417\u0412\u0410\u041d\u0418\u0415 (\u041d\u0415\u041e\u0411\u042f\u0417\u0410\u0422\u0415\u041b\u042c\u041d\u041e)')
  'ja' = @('\u30ab\u30ec\u30f3\u30c0\u30fc', '\u9031\u9593\u30b9\u30b1\u30b8\u30e5\u30fc\u30eb', '\u30c7\u30a4\u30ea\u30fc\u6307\u4ee4', '\u30a2\u30d7\u30ea', '\u30bf\u30a4\u30c8\u30eb', '\u5b8c\u4e86', '\u30ad\u30e3\u30f3\u30bb\u30eb', '\u30a6\u30a7\u30d6\u30b5\u30a4\u30c8 // \u30a2\u30c9\u30ec\u30b9', '\u540d\u524d\uff08\u4efb\u610f\uff09')
  'ko' = @('\uce98\ub9b0\ub354', '\uc8fc\uac04 \uc77c\uc815\ud45c', '\uc77c\uc77c \uc9c0\ub839', '\uc571', '\uc81c\ubaa9', '\uc644\ub8cc', '\ucde8\uc18c', '\uc6f9\uc0ac\uc774\ud2b8 // \uc8fc\uc18c', '\uc774\ub984 (\uc120\ud0dd)')
  'zh' = @('\u65e5\u5386', '\u6bcf\u5468\u65e5\u7a0b', '\u6bcf\u65e5\u6307\u4ee4', '\u5e94\u7528', '\u6807\u9898', '\u5b8c\u6210', '\u53d6\u6d88', '\u7f51\u7ad9 // \u7f51\u5740', '\u540d\u79f0\uff08\u53ef\u9009\uff09')
}
function Get-AskText([string]$lang, [string]$kind) {
  $t = $AskText[$lang]
  if (-not $t) { $t = $AskText['en'] }
  $w = @($t | ForEach-Object { [regex]::Unescape($_) })
  $i = @('cal', 'sched', 'order', 'app').IndexOf($kind)
  $head = if ($i -ge 0) { $w[$i] + ' // ' + $w[4] } else { $w[4] }
  return @($head, $w[5], $w[6])
}
# ADD WEBSITE's box: heading, done, cancel, the label of its optional name field.
function Get-WebText([string]$lang) {
  $t = $AskText[$lang]
  if (-not $t) { $t = $AskText['en'] }
  $w = @($t | ForEach-Object { [regex]::Unescape($_) })
  return @($w[7], $w[5], $w[6], $w[8])
}

# ---------- program shortcuts ----------

# One line per shortcut in shortcuts.txt: id <TAB> name <TAB> path [<TAB> flags]. The path is only ever one the
# user picked in the file window below, or (flag w, version 8) a website address typed into the helper's own box;
# requests can open, rename, move or remove an entry, never name a file or an address themselves. Flags (version 8):
# w website, r a .ps1 added by version 8 or newer (it runs; one added earlier still opens as before, usually in
# Notepad), h a script confirmed in the helper's own box to run without a window. Lines without flags stay
# readable by older helpers; an older helper drops lines with flags when it next saves the list.
$Apps = New-Object System.Collections.Generic.List[object]
$IconCache = @{}
$ScriptKinds = @('.cmd', '.bat', '.ps1')

# A website shortcut: an absolute http or https address with a host, at most 2048 characters.
function Test-WebUrl([string]$u) {
  if (-not $u -or $u.Length -gt 2048) { return $false }
  $uri = $null
  if (-not [Uri]::TryCreate($u, [UriKind]::Absolute, [ref]$uri)) { return $false }
  return [bool](($uri.Scheme -eq 'http' -or $uri.Scheme -eq 'https') -and $uri.Host)
}

# What was typed into ADD WEBSITE as an address, or '' when it is not one. "example.com" becomes https://example.com/;
# spaces inside become %20. The stored (encoded) form must still pass Test-WebUrl when the list is read again.
function ConvertTo-WebUrl([string]$s) {
  $s = ($s -replace '[\x00-\x1f\x7f]', '').Trim()
  if (-not $s) { return '' }
  if ($s -notmatch '^[a-zA-Z][a-zA-Z0-9+.-]*://') { $s = 'https://' + $s }
  $uri = $null
  if (-not [Uri]::TryCreate($s, [UriKind]::Absolute, [ref]$uri)) { return '' }
  $abs = $uri.AbsoluteUri
  if (-not (Test-WebUrl $abs)) { return '' }
  return $abs
}

function Get-Kind($entry) { if ($entry.web) { return '' }; return [IO.Path]::GetExtension($entry.path).ToLowerInvariant() }

# A shortcut that runs as a script: .cmd and .bat (as they always did), and a .ps1 added by version 8 or newer.
function Test-Script($entry) {
  $k = Get-Kind $entry
  return ($k -eq '.cmd' -or $k -eq '.bat' -or ($k -eq '.ps1' -and $entry.run))
}

# A shortcut's own picture (a website's icon or one you chose): icons\<id>.png.
function Get-IconFile([string]$id) { return (Join-Path $IconDir ($id + '.png')) }

# Also stops a website icon still being fetched for it from landing afterwards.
function Remove-IconFile([string]$id) {
  [YoRHaHelperIcon]::Delete((Get-IconFile $id))
  $IconCache.Remove('own|' + $id)
}

# A website's icon, fetched on a thread of its own (only announced in a dry run).
function Start-IconFetch($entry) {
  if ($DryRun) { Write-Host "[DRY] would fetch the icon of: $($entry.name)"; return }
  [YoRHaHelperFavicon]::Start($entry.path, (Get-IconFile $entry.id))
}

function Get-CleanName([string]$s, [int]$max) {
  $s = ($s -replace '[\x00-\x1f\x7f-\x9f\u2028\u2029]', ' ' -replace '\s+', ' ').Trim()
  if ($s.Length -gt $max) {
    $n = $max
    if ([char]::IsHighSurrogate($s[$n - 1])) { $n-- } # do not cut an emoji (two UTF-16 units) in half
    $s = $s.Substring(0, $n).Trim()
  }
  return $s
}

if (Test-Path -LiteralPath $AppsFile) {
  foreach ($line in [IO.File]::ReadAllLines($AppsFile, [Text.Encoding]::UTF8)) {
    $f = $line -split "`t"
    if ($f.Length -lt 3 -or $f.Length -gt 4 -or $f[0] -notmatch '^[0-9a-f]{8}$') { continue }
    $name = Get-CleanName $f[1] 40
    $file = $f[2]
    $flags = if ($f.Length -eq 4) { $f[3] } else { '' }
    $web = $flags.Contains('w')
    # A damaged or hand-edited line is skipped; it must never keep the helper from starting.
    if (-not $name) { continue }
    if ($web) {
      if (-not (Test-WebUrl $file)) { continue }
    } else {
      if ($file.IndexOfAny([IO.Path]::GetInvalidPathChars()) -ge 0) { continue }
      try { if (-not [IO.Path]::IsPathRooted($file)) { continue } } catch { continue }
    }
    $dup = @($Apps | Where-Object { $_.id -eq $f[0] }).Count
    if ($Apps.Count -lt $MaxApps -and -not $dup) {
      $Apps.Add([pscustomobject]@{ id = $f[0]; name = $name; path = $file; web = $web; run = $flags.Contains('r'); hidden = $flags.Contains('h') })
    }
  }
}

function Save-Apps {
  if (-not (Test-Path -LiteralPath $KeyDir)) { New-Item -ItemType Directory -Path $KeyDir | Out-Null }
  $lines = @($Apps | ForEach-Object {
    $fl = $(if ($_.web) { 'w' } else { '' }) + $(if ($_.run) { 'r' } else { '' }) + $(if ($_.hidden) { 'h' } else { '' })
    $_.id + "`t" + $_.name + "`t" + $_.path + $(if ($fl) { "`t" + $fl } else { '' })
  })
  [IO.File]::WriteAllLines($AppsFile, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
}

function Find-App([string]$id) {
  foreach ($a in $Apps) { if ($a.id -eq $id) { return $a } }
  return $null
}

# A shortcut on a network share (\\server\share\...) is not checked or read: an offline share would hold the
# helper for the whole network timeout.
function Test-NetPath([string]$file) { return $file.StartsWith('\\') }

function Test-AppFile([string]$file) {
  if (Test-NetPath $file) { return $true }
  try { return [bool](Test-Path -LiteralPath $file) } catch { return $false }
}

function Get-AppIcon($entry) {
  # Its own picture first (one cache entry per shortcut, read again when the file changes), then the one
  # Windows shows for it.
  $own = Get-IconFile $entry.id
  $fi = $null
  try { $fi = Get-Item -LiteralPath $own -ErrorAction Stop } catch { }
  if ($fi) {
    $ck = 'own|' + $entry.id
    $c = $IconCache[$ck]
    if (-not $c -or $c.ticks -ne $fi.LastWriteTimeUtc.Ticks) {
      $png = ''
      if ($fi.Length -le 29000) { try { $png = [Convert]::ToBase64String([IO.File]::ReadAllBytes($own)) } catch { } }
      $c = @{ ticks = $fi.LastWriteTimeUtc.Ticks; png = $png }
      $IconCache[$ck] = $c
    }
    if ($c.png) { return $c.png }
  }
  if ($entry.web) {
    if (-not $IconCache.ContainsKey('type|.url')) { $IconCache['type|.url'] = [YoRHaHelperIcon]::PngForType('.url') }
    return $IconCache['type|.url']
  }
  $file = $entry.path
  if (-not $IconCache.ContainsKey($file)) {
    $png = ''
    if (-not (Test-NetPath $file) -and (Test-AppFile $file)) { $png = [YoRHaHelperIcon]::Png($file) }
    $IconCache[$file] = $(if ($png.Length -le 40000) { $png } else { '' })
  }
  return $IconCache[$file]
}

# The list for the wallpaper: names, kinds and icons. Locations and addresses stay in the helper.
function Get-AppsJson {
  $items = foreach ($a in $Apps) {
    if ($a.web) {
      $kind = 'web'
      $missing = 'false'
    } else {
      $kind = ([IO.Path]::GetExtension($a.path).TrimStart('.').ToLowerInvariant()) -replace '[^a-z0-9]', ''
      if ($kind.Length -gt 8) { $kind = $kind.Substring(0, 8) }
      $missing = if (Test-AppFile $a.path) { 'false' } else { 'true' }
    }
    $hidden = if ($a.hidden) { 'true' } else { 'false' }
    $script = if (Test-Script $a) { 'true' } else { 'false' }
    '{"id":"' + $a.id + '","name":' + (ConvertTo-JsonString $a.name) + ',"kind":"' + $kind + '","missing":' + $missing +
      ',"script":' + $script + ',"hidden":' + $hidden + ',"icon":"' + (Get-AppIcon $a) + '"}'
  }
  return '{"ok":true,"max":' + $MaxApps + ',"apps":[' + ((@($items)) -join ',') + ']}'
}

function New-AppId {
  do {
    $bytes = New-Object byte[] 4
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($bytes)
    $rng.Dispose()
    $id = ($bytes | ForEach-Object { $_.ToString('x2') }) -join ''
  } while (Find-App $id)
  return $id
}

# The file window's words are the helper's own; pages choose only the language. \u escapes keep this file ASCII.
$PickText = @{
  'en' = @('YoRHa Helper // Add a shortcut to YoRHa Terminal', 'Programs and shortcuts', 'All files', 'Scripts')
  'de' = @('YoRHa Helper // Verkn\u00fcpfung zu YoRHa Terminal hinzuf\u00fcgen', 'Programme und Verkn\u00fcpfungen', 'Alle Dateien', 'Skripte')
  'fr' = @('YoRHa Helper // Ajouter un raccourci \u00e0 YoRHa Terminal', 'Programmes et raccourcis', 'Tous les fichiers', 'Scripts')
  'es' = @('YoRHa Helper // A\u00f1adir un acceso directo a YoRHa Terminal', 'Programas y accesos directos', 'Todos los archivos', 'Scripts')
  'pt' = @('YoRHa Helper // Adicionar um atalho ao YoRHa Terminal', 'Programas e atalhos', 'Todos os arquivos', 'Scripts')
  'ru' = @('YoRHa Helper // \u0414\u043e\u0431\u0430\u0432\u0438\u0442\u044c \u044f\u0440\u043b\u044b\u043a \u0432 YoRHa Terminal', '\u041f\u0440\u043e\u0433\u0440\u0430\u043c\u043c\u044b \u0438 \u044f\u0440\u043b\u044b\u043a\u0438', '\u0412\u0441\u0435 \u0444\u0430\u0439\u043b\u044b', '\u0421\u043a\u0440\u0438\u043f\u0442\u044b')
  'ja' = @('YoRHa Helper // YoRHa Terminal \u306b\u30b7\u30e7\u30fc\u30c8\u30ab\u30c3\u30c8\u3092\u8ffd\u52a0', '\u30d7\u30ed\u30b0\u30e9\u30e0\u3068\u30b7\u30e7\u30fc\u30c8\u30ab\u30c3\u30c8', '\u3059\u3079\u3066\u306e\u30d5\u30a1\u30a4\u30eb', '\u30b9\u30af\u30ea\u30d7\u30c8')
  'ko' = @('YoRHa Helper // YoRHa Terminal\uc5d0 \ubc14\ub85c \uac00\uae30 \ucd94\uac00', '\ud504\ub85c\uadf8\ub7a8 \ubc0f \ubc14\ub85c \uac00\uae30', '\ubaa8\ub4e0 \ud30c\uc77c', '\uc2a4\ud06c\ub9bd\ud2b8')
  'zh' = @('YoRHa Helper // \u5411 YoRHa Terminal \u6dfb\u52a0\u5feb\u6377\u65b9\u5f0f', '\u7a0b\u5e8f\u548c\u5feb\u6377\u65b9\u5f0f', '\u6240\u6709\u6587\u4ef6', '\u811a\u672c')
}
function Get-PickText([string]$lang) {
  $t = $PickText[$lang]
  if (-not $t) { $t = $PickText['en'] }
  return @($t | ForEach-Object { [regex]::Unescape($_) })
}

# The Windows file window (YoRHaHelperUi.Pick, on its own thread). It does not follow shortcuts, so a .lnk keeps
# its own arguments and start folder. Left open, it closes itself after three minutes; it also closes when the
# page that asked for it goes away.
function Start-Picker([string]$lang) {
  $t = Get-PickText $lang
  $filter = ($t[1] -replace '\|', ' ') + '|*.exe;*.lnk;*.url;*.appref-ms|' + ($t[3] -replace '\|', ' ') + '|*.cmd;*.bat;*.ps1|' +
    ($t[2] -replace '\|', ' ') + '|*.*'
  return [YoRHaHelperUi]::Pick($t[0], $filter, [Environment]::GetFolderPath('Desktop'), 180)
}

$PickIconText = @{
  'en' = @('YoRHa Helper // Choose an icon for a shortcut', 'Pictures, icons and programs')
  'de' = @('YoRHa Helper // Symbol f\u00fcr eine Verkn\u00fcpfung w\u00e4hlen', 'Bilder, Symbole und Programme')
  'fr' = @('YoRHa Helper // Choisir une ic\u00f4ne pour un raccourci', 'Images, ic\u00f4nes et programmes')
  'es' = @('YoRHa Helper // Elegir un icono para un acceso directo', 'Im\u00e1genes, iconos y programas')
  'pt' = @('YoRHa Helper // Escolher um \u00edcone para um atalho', 'Imagens, \u00edcones e programas')
  'ru' = @('YoRHa Helper // \u0412\u044b\u0431\u0440\u0430\u0442\u044c \u0437\u043d\u0430\u0447\u043e\u043a \u0434\u043b\u044f \u044f\u0440\u043b\u044b\u043a\u0430', '\u0418\u0437\u043e\u0431\u0440\u0430\u0436\u0435\u043d\u0438\u044f, \u0437\u043d\u0430\u0447\u043a\u0438 \u0438 \u043f\u0440\u043e\u0433\u0440\u0430\u043c\u043c\u044b')
  'ja' = @('YoRHa Helper // \u30b7\u30e7\u30fc\u30c8\u30ab\u30c3\u30c8\u306e\u30a2\u30a4\u30b3\u30f3\u3092\u9078\u629e', '\u753b\u50cf\u3001\u30a2\u30a4\u30b3\u30f3\u3001\u30d7\u30ed\u30b0\u30e9\u30e0')
  'ko' = @('YoRHa Helper // \ubc14\ub85c \uac00\uae30 \uc544\uc774\ucf58 \uc120\ud0dd', '\uc774\ubbf8\uc9c0, \uc544\uc774\ucf58 \ubc0f \ud504\ub85c\uadf8\ub7a8')
  'zh' = @('YoRHa Helper // \u4e3a\u5feb\u6377\u65b9\u5f0f\u9009\u62e9\u56fe\u6807', '\u56fe\u7247\u3001\u56fe\u6807\u548c\u7a0b\u5e8f')
}

# NO WINDOW (version 8) asks in the helper's own box first, naming the file itself (a name in the list can be
# changed by any page holding the key, the file name cannot). Text, button; CANCEL comes from $AskText.
$ConfirmText = @{
  'en' = @('Run {file} without a window? You will not see it while it runs. If you did not ask for this in YoRHa Terminal, press CANCEL.', 'NO WINDOW')
  'de' = @('{file} ohne Fenster ausf\u00fchren? W\u00e4hrend es l\u00e4uft, siehst du es nicht. Wenn du das nicht in YoRHa Terminal angefordert hast, dr\u00fccke ABBRECHEN.', 'OHNE FENSTER')
  'fr' = @('Ex\u00e9cuter {file} sans fen\u00eatre ? Vous ne le verrez pas pendant son ex\u00e9cution. Si vous ne l\u0027avez pas demand\u00e9 dans YoRHa Terminal, appuyez sur ANNULER.', 'SANS FEN\u00caTRE')
  'es' = @('\u00bfEjecutar {file} sin ventana? No lo ver\u00e1s mientras se ejecuta. Si no lo pediste en YoRHa Terminal, pulsa CANCELAR.', 'SIN VENTANA')
  'pt' = @('Executar {file} sem janela? Voc\u00ea n\u00e3o o ver\u00e1 enquanto ele roda. Se voc\u00ea n\u00e3o pediu isso no YoRHa Terminal, clique em CANCELAR.', 'SEM JANELA')
  'ru' = @('\u0417\u0430\u043f\u0443\u0441\u043a\u0430\u0442\u044c {file} \u0431\u0435\u0437 \u043e\u043a\u043d\u0430? \u041f\u043e\u043a\u0430 \u043e\u043d \u0440\u0430\u0431\u043e\u0442\u0430\u0435\u0442, \u0432\u044b \u0435\u0433\u043e \u043d\u0435 \u0443\u0432\u0438\u0434\u0438\u0442\u0435. \u0415\u0441\u043b\u0438 \u0432\u044b \u043d\u0435 \u043f\u0440\u043e\u0441\u0438\u043b\u0438 \u043e\u0431 \u044d\u0442\u043e\u043c \u0432 YoRHa Terminal, \u043d\u0430\u0436\u043c\u0438\u0442\u0435 \u041e\u0422\u041c\u0415\u041d\u0410.', '\u0411\u0415\u0417 \u041e\u041a\u041d\u0410')
  'ja' = @('{file} \u3092\u30a6\u30a3\u30f3\u30c9\u30a6\u306a\u3057\u3067\u5b9f\u884c\u3057\u307e\u3059\u304b\uff1f\u5b9f\u884c\u4e2d\u306f\u8868\u793a\u3055\u308c\u307e\u305b\u3093\u3002YoRHa Terminal \u3067\u4f9d\u983c\u3057\u3066\u3044\u306a\u3044\u5834\u5408\u306f \u30ad\u30e3\u30f3\u30bb\u30eb \u3092\u62bc\u3057\u3066\u304f\u3060\u3055\u3044\u3002', '\u30a6\u30a3\u30f3\u30c9\u30a6\u306a\u3057')
  'ko' = @('{file}\uc744(\ub97c) \ucc3d \uc5c6\uc774 \uc2e4\ud589\ud560\uae4c\uc694? \uc2e4\ud589\ub418\ub294 \ub3d9\uc548 \ubcf4\uc774\uc9c0 \uc54a\uc2b5\ub2c8\ub2e4. YoRHa Terminal\uc5d0\uc11c \uc694\uccad\ud558\uc9c0 \uc54a\uc558\ub2e4\uba74 \ucde8\uc18c\ub97c \ub204\ub974\uc138\uc694.', '\ucc3d \uc5c6\uc74c')
  'zh' = @('\u8981\u5728\u65e0\u7a97\u53e3\u72b6\u6001\u4e0b\u8fd0\u884c {file} \u5417\uff1f\u8fd0\u884c\u671f\u95f4\u4f60\u5c06\u770b\u4e0d\u5230\u5b83\u3002\u5982\u679c\u8fd9\u4e0d\u662f\u4f60\u5728 YoRHa Terminal \u4e2d\u53d1\u8d77\u7684\uff0c\u8bf7\u6309\u201c\u53d6\u6d88\u201d\u3002', '\u65e0\u7a97\u53e3')
}

# CHANGE ICON (version 8): the same file window, for a picture, an .ico or a program whose icon you want.
function Start-IconPicker([string]$lang) {
  $t = $PickIconText[$lang]
  if (-not $t) { $t = $PickIconText['en'] }
  $t = @($t | ForEach-Object { [regex]::Unescape($_) })
  $all = (Get-PickText $lang)[2]
  $filter = ($t[1] -replace '\|', ' ') + '|*.png;*.jpg;*.jpeg;*.gif;*.bmp;*.ico;*.exe;*.lnk|' + ($all -replace '\|', ' ') + '|*.*'
  return [YoRHaHelperUi]::Pick($t[0], $filter, [Environment]::GetFolderPath('MyPictures'), 180)
}

# Opening is limited to one program a second and ten a minute; the file window to one every 3 seconds.
$AppGate = @{ pickNext = [DateTime]::MinValue; iconNext = @{}; opened = New-Object System.Collections.Generic.Queue[DateTime] }
function Test-OpenGate {
  $now = [DateTime]::UtcNow
  while ($AppGate.opened.Count -and ($now - $AppGate.opened.Peek()).TotalSeconds -ge 60) { [void]$AppGate.opened.Dequeue() }
  if ($AppGate.opened.Count -ge 10) { return $false }
  if ($AppGate.opened.Count -and ($now - @($AppGate.opened)[-1]).TotalMilliseconds -lt 1000) { return $false }
  $AppGate.opened.Enqueue($now)
  return $true
}

function Open-App($entry) {
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $entry.path
  $psi.UseShellExecute = $true
  if (-not $entry.web) {
    $dir = Split-Path -Parent $entry.path
    if ($dir) { $psi.WorkingDirectory = $dir }
    # A .ps1 added by version 8 runs (Windows would open it in Notepad). It is a file you chose yourself, so
    # PowerShell's execution policy is not asked again. Everything starts through the shell (UseShellExecute), so
    # nothing inherits the helper's handles, its listening socket included. A script set to NO WINDOW (confirmed in
    # the helper's own box) gets a console that starts hidden, the way the helper's own sign-in start works.
    if (Test-Script $entry) {
      if ((Get-Kind $entry) -eq '.ps1') {
        $psi.FileName = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $psi.Arguments = '-NoProfile -ExecutionPolicy Bypass ' + $(if ($entry.hidden) { '-WindowStyle Hidden ' } else { '' }) +
          '-File "' + $entry.path + '"'
      }
      if ($entry.hidden) { $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden }
    }
  }
  $proc = [System.Diagnostics.Process]::Start($psi)
  if ($proc) { $proc.Dispose() }
}

# ---------- requests ----------

# Pages allowed to send commands. A request without an Origin header comes from a program on this PC.
# The wallpaper itself (file://) sends Origin "null", which sandboxed frames on any website can send too,
# so every command also needs a pairing key.
function Test-Origin([string]$o) {
  if (-not $o) { return $true }
  if ($o -eq 'null' -or $o -like 'file://*') { return $true }
  if ($o -match '^https?://(localhost|127\.0\.0\.1)(:\d+)?$') { return $true }
  if ($o -eq 'https://calebfrums.github.io') { return $true }
  return $false
}

# A website that points its own domain at 127.0.0.1 (DNS rebinding) still sends its own Host name.
function Test-HostHeader([string]$h) {
  if (-not $h) { return $false }
  $h = $h.ToLowerInvariant()
  return ($h -eq "127.0.0.1:$Port" -or $h -eq "localhost:$Port")
}

function ConvertTo-JsonString([string]$s) {
  $sb = New-Object System.Text.StringBuilder
  [void]$sb.Append('"')
  foreach ($ch in $s.ToCharArray()) {
    $c = [int]$ch
    if ($ch -eq '"') { [void]$sb.Append('\"') }
    elseif ($ch -eq '\') { [void]$sb.Append('\\') }
    elseif ($c -lt 32) { [void]$sb.Append(' ') }
    else { [void]$sb.Append($ch) }
  }
  [void]$sb.Append('"')
  return $sb.ToString()
}

function Get-Query([string]$query, [string]$name) {
  foreach ($pair in ($query -split '&')) {
    $kv = $pair -split '=', 2
    if ($kv[0] -eq $name -and $kv.Length -eq 2) { return [Uri]::UnescapeDataString($kv[1].Replace('+', ' ')) }
  }
  return ''
}

# ---------- connections ----------

# One loop on this thread answers every request; the helper's windows run on threads of their own. A request
# that opens a window (pairing, text box, file window) stays open until the window closes, and gets its answer
# then; meanwhile pings, music keys and shortcuts are answered at once. Socket.Select watches the listener and
# every connection, so a page that hangs up (the wallpaper reloaded, a website gave up) closes its window, and
# a connection that is slow to send its headers (or never sends them) cannot hold anything up.
$Clients = New-Object System.Collections.Generic.List[object]
# The open window of each kind (its connection), or $null. At most one of each.
$WinOpen = @{ pair = $null; input = $null; pick = $null; web = $null; confirm = $null }
$Scratch = New-Object byte[] 8192
$MaxHalf = 16           # connections still sending their headers; a new one drops the oldest
$HeadSeconds = 3        # time to send the headers
$WindowMinutes = 10     # a window that has not closed after this long is given up (its thread is stuck)

function New-Client($sock) {
  $sock.Blocking = $true # (it inherits the listener's non-blocking mode)
  $sock.SendTimeout = 3000
  $sock.NoDelay = $true
  return [pscustomobject]@{
    sock = $sock; buf = (New-Object byte[] 8192); len = 0; since = [DateTime]::UtcNow; state = 'head'
    kind = ''; job = $null; opened = [DateTime]::MinValue; drained = 0; code = ''; replied = $false; target = ''
  }
}

function Send-Reply($cl, [int]$code, [string]$status, [string]$body) {
  if (-not $cl.sock -or $cl.replied) { return } # the page hung up (nobody to answer), or it has its answer
  $cl.replied = $true
  $head = "HTTP/1.1 $code $status`r`n" +
    "Content-Type: application/json; charset=utf-8`r`n" +
    "Access-Control-Allow-Origin: *`r`n" +
    "Access-Control-Allow-Methods: GET, POST, OPTIONS`r`n" +
    "Access-Control-Allow-Private-Network: true`r`n" +
    "Cache-Control: no-store`r`n" +
    "Content-Length: " + [Text.Encoding]::UTF8.GetByteCount($body) + "`r`n" +
    "Connection: close`r`n`r`n"
  $bytes = [Text.Encoding]::UTF8.GetBytes($head + $body)
  try { [void]$cl.sock.Send($bytes) } catch { }
}

# Closes the socket only. A connection with a window keeps waiting for that window to finish.
function Close-Socket($cl) {
  if (-not $cl.sock) { return }
  try {
    # Read what is left of the request first, so closing does not reset the connection under the reply.
    for ($i = 0; $i -lt 8 -and $cl.sock.Available -gt 0; $i++) { [void]$cl.sock.Receive($Scratch) }
  } catch { }
  try { $cl.sock.Close() } catch { }
  $cl.sock = $null
}

function Close-Client($cl) {
  Close-Socket $cl
  $cl.state = 'closed'
}

# The page that asked for a window hung up: close the window as if cancelled, and never watch this
# connection again (a closed socket always reads as ready, so watching it would make the loop spin).
function Stop-Window($cl) {
  if ($cl.job) { $cl.job.Cancel() }
  Close-Socket $cl
}

function Start-Window($cl, [string]$kind, $job) {
  $cl.kind = $kind
  $cl.job = $job
  $cl.opened = [DateTime]::UtcNow
  $cl.state = 'window'
  $WinOpen[$kind] = $cl
}

# Runs exactly once per window, when it closed (or was given up: $forced). Frees that kind of window first,
# so an error further down can never keep it blocked, then answers the page if it is still there.
function Complete-Window($cl, [bool]$forced) {
  if ($cl.state -ne 'window') { return }
  $cl.state = 'closing'
  $kind = $cl.kind
  $WinOpen[$kind] = $null
  $job = $cl.job
  $ok = (-not $forced) -and $job.Ok
  $text = if ($ok) { [string]$job.Text } else { $null }
  try {
    if ($kind -eq 'pair') {
      $PairGate.next = [DateTime]::UtcNow.AddSeconds(10)
      # A page that hung up gets no key, even when the code matched: nobody would receive it.
      if ($ok -and $cl.sock -and ($text -replace '\s', '') -eq $cl.code) {
        $PairGate.fails = 0
        $newKey = New-Key
        if ($DryRun) { Write-Host '[DRY] paired a wallpaper' }
        Send-Reply $cl 200 'OK' ('{"ok":true,"key":"' + $newKey + '"}')
      } else {
        $PairGate.fails++
        if ($PairGate.fails -ge 3) {
          $PairGate.fails = 0
          $PairGate.lockUntil = [DateTime]::UtcNow.AddMinutes(10)
        }
        if ($DryRun) { Write-Host '[DRY] the pairing box closed without a match' }
        if (-not $ok) { Send-Reply $cl 200 'OK' '{"ok":false,"cancel":true}' }
        else { Send-Reply $cl 200 'OK' '{"ok":false,"error":"mismatch"}' }
      }
    } elseif ($kind -eq 'input') {
      $InputGate.next = [DateTime]::UtcNow.AddSeconds(2)
      if (-not $ok) { Send-Reply $cl 200 'OK' '{"ok":false,"cancel":true}' }
      else { Send-Reply $cl 200 'OK' ('{"ok":true,"text":' + (ConvertTo-JsonString $text) + '}') }
    } elseif ($kind -eq 'web') {
      # ADD WEBSITE: the address you typed in the helper's own box. Added even if the page went away meanwhile.
      $AppGate.pickNext = [DateTime]::UtcNow.AddSeconds(3)
      $url = if ($ok) { ConvertTo-WebUrl $text } else { '' }
      if (-not $ok -or -not ([string]$text).Trim()) {
        Send-Reply $cl 200 'OK' '{"ok":false,"cancel":true}'
      } elseif (-not $url) {
        Send-Reply $cl 200 'OK' '{"ok":false,"error":"url"}'
      } else {
        $same = $null
        # Paths and queries are case-sensitive in an address.
        foreach ($a in $Apps) { if ($a.web -and $a.path -ceq $url) { $same = $a } }
        if ($same) {
          Send-Reply $cl 200 'OK' ('{"ok":true,"same":true,"id":"' + $same.id + '"}')
        } elseif ($Apps.Count -ge $MaxApps) {
          Send-Reply $cl 200 'OK' '{"ok":false,"error":"full"}'
        } else {
          # The name typed under the address, else the site's host.
          $name = Get-CleanName ([string]$job.Text2) 40
          if (-not $name) { $name = Get-CleanName (([Uri]$url).Host -replace '^www\.', '') 40 }
          if (-not $name) { $name = 'WEB' }
          $id = New-AppId
          $new = [pscustomobject]@{ id = $id; name = $name; path = $url; web = $true; run = $false; hidden = $false }
          $Apps.Add($new)
          Save-Apps
          Start-IconFetch $new
          if ($DryRun) { Write-Host "[DRY] added a website: $name" }
          Send-Reply $cl 200 'OK' ('{"ok":true,"id":"' + $id + '","fetching":true}')
        }
      }
    } elseif ($kind -eq 'confirm') {
      # NO WINDOW, confirmed (or not) in the helper's own box.
      $AppGate.pickNext = [DateTime]::UtcNow.AddSeconds(3)
      $entry = Find-App $cl.target
      if (-not $ok) {
        Send-Reply $cl 200 'OK' '{"ok":false,"cancel":true}'
      } elseif (-not $entry -or -not (Test-Script $entry)) {
        Send-Reply $cl 404 'Not Found' '{"ok":false,"error":"id"}'
      } else {
        $entry.hidden = $true
        Save-Apps
        if ($DryRun) { Write-Host "[DRY] no window for: $($entry.name)" }
        Send-Reply $cl 200 'OK' '{"ok":true}'
      }
    } elseif ($cl.target) {
      # CHANGE ICON: a picture, .ico or program chosen in the helper's own file window.
      $AppGate.pickNext = [DateTime]::UtcNow.AddSeconds(3)
      $entry = Find-App $cl.target
      if (-not $ok -or -not $text) {
        Send-Reply $cl 200 'OK' '{"ok":false,"cancel":true}'
      } elseif (-not $entry) {
        Send-Reply $cl 404 'Not Found' '{"ok":false,"error":"id"}'
      } elseif ([YoRHaHelperIcon]::SaveFrom($text, (Get-IconFile $entry.id))) {
        $IconCache.Remove('own|' + $entry.id)
        if ($DryRun) { Write-Host "[DRY] new icon for: $($entry.name)" }
        Send-Reply $cl 200 'OK' '{"ok":true}'
      } else {
        Send-Reply $cl 200 'OK' '{"ok":false,"error":"icon"}'
      }
    } else {
      $AppGate.pickNext = [DateTime]::UtcNow.AddSeconds(3)
      # A file the user chose in the helper's own window is added even if the page went away meanwhile.
      if (-not $ok -or -not $text) {
        Send-Reply $cl 200 'OK' '{"ok":false,"cancel":true}'
      } else {
        $same = $null
        foreach ($a in $Apps) { if (-not $a.web -and $a.path -eq $text) { $same = $a } }
        if ($same) {
          Send-Reply $cl 200 'OK' ('{"ok":true,"same":true,"id":"' + $same.id + '"}')
        } elseif ($Apps.Count -ge $MaxApps) {
          Send-Reply $cl 200 'OK' '{"ok":false,"error":"full"}'
        } else {
          $name = Get-CleanName ([IO.Path]::GetFileNameWithoutExtension($text)) 40
          if (-not $name) { $name = 'APP' }
          $id = New-AppId
          # A .ps1 chosen now runs when opened (r); one added by an older helper keeps opening as it did.
          $run = [IO.Path]::GetExtension($text).ToLowerInvariant() -eq '.ps1'
          $Apps.Add([pscustomobject]@{ id = $id; name = $name; path = $text; web = $false; run = $run; hidden = $false })
          Save-Apps
          if ($DryRun) { Write-Host "[DRY] added a shortcut: $name" }
          Send-Reply $cl 200 'OK' ('{"ok":true,"id":"' + $id + '"}')
        }
      }
    }
  } catch {
    # Saving failed (keys.txt or shortcuts.txt locked, disk full): say so rather than just hang up.
    Send-Reply $cl 500 'Internal Server Error' '{"ok":false,"error":"helper"}'
  } finally {
    Close-Client $cl
  }
}

# One complete request (headers up to $end): answers it at once, or opens a window and leaves the
# connection waiting (state 'window').
function Invoke-Request($cl, [int]$end) {
  $lines = [Text.Encoding]::ASCII.GetString($cl.buf, 0, $end) -split "`r?`n"
  $first = $lines[0]
  if (-not $first) { return }
  $origin = $null
  $hostHeader = $null
  $fromBrowser = $false
  $complete = $false
  for ($i = 1; $i -lt $lines.Length -and $i -le 100; $i++) {
    $h = $lines[$i]
    if ($h -eq '') { $complete = $true; break }
    if ($h -match '^Origin:\s*(.*)$') { $origin = $Matches[1].Trim() }
    elseif ($h -match '^Host:\s*(.*)$') { $hostHeader = $Matches[1].Trim() }
    elseif ($h -match '^(Sec-Fetch-|Referer:)') { $fromBrowser = $true }
  }
  $parts = $first -split ' '
  $method = $parts[0]
  $target = if ($parts.Length -gt 1) { $parts[1] } else { '' }
  $path = ($target -split '\?', 2)[0]
  $query = if ($target.Contains('?')) { ($target -split '\?', 2)[1] } else { '' }
  $key = Get-Query $query 'k'

  # Too many headers: the checks below could not see Host or Origin.
  if (-not $complete) {
    Send-Reply $cl 400 'Bad Request' '{"ok":false,"error":"headers"}'
  } elseif (-not (Test-HostHeader $hostHeader)) {
    Send-Reply $cl 403 'Forbidden' '{"ok":false,"error":"host"}'
  } elseif ($method -eq 'OPTIONS' -and -not (Test-Origin $origin)) {
    Send-Reply $cl 403 'Forbidden' '{"ok":false,"error":"origin"}'
  } elseif ($method -eq 'OPTIONS') {
    Send-Reply $cl 204 'No Content' ''
  } elseif ($method -eq 'GET' -and $path -eq '/yorha/ping') {
    $isPaired = if (Test-Key $key) { 'true' } else { 'false' }
    Send-Reply $cl 200 'OK' ('{"ok":true,"app":"' + $App + '","version":' + $Version + ',"input":true,"pair":true,"apps":true,"threads":true,"stats":true,"web":true,"paired":' + $isPaired + '}')
  } elseif (-not (Test-Origin $origin)) {
    if ($DryRun) { Write-Host '[DRY] refused a request from a website' }
    Send-Reply $cl 403 'Forbidden' '{"ok":false,"error":"origin"}'
  } elseif ($method -eq 'POST' -and $path -eq '/yorha/pair') {
    $code = (Get-Query $query 'c') -replace '\s', ''
    $now = [DateTime]::UtcNow
    if ($code -notmatch '^\d{6}$') {
      Send-Reply $cl 400 'Bad Request' '{"ok":false,"error":"code"}'
    } elseif ($now -lt $PairGate.lockUntil) {
      if ($DryRun) { Write-Host '[DRY] refused a pairing request (too many tries)' }
      Send-Reply $cl 429 'Too Many Requests' '{"ok":false,"error":"wait"}'
    } elseif ($WinOpen.pair -or $now -lt $PairGate.next) {
      # A pairing box is open, or one closed less than 10 s ago.
      Send-Reply $cl 429 'Too Many Requests' '{"ok":false,"error":"busy"}'
    } else {
      $pt = Get-PairText ((Get-Query $query 'lang').ToLowerInvariant())
      if ($DryRun) { Write-Host '[DRY] opening the pairing box' }
      $job = [YoRHaHelperUi]::Ask(('YORHA HELPER // ' + $pt[1]), '', 12, $pt[1], $pt[2], 'YoRHa Helper', $pt[0], 90)
      Start-Window $cl 'pair' $job
      $cl.code = $code
    }
  } elseif ($method -eq 'POST' -and $path -eq '/yorha/quit' -and -not $origin -and -not $fromBrowser) {
    # Only -Stop, -Install and -Uninstall on this PC: browsers send Origin or Sec-Fetch-* headers.
    Send-Reply $cl 200 'OK' '{"ok":true}'
    $script:running = $false
  } elseif ($method -eq 'POST' -and -not (Test-Key $key)) {
    if ($DryRun) { Write-Host '[DRY] refused a request from a page that is not paired' }
    Send-Reply $cl 401 'Unauthorized' '{"ok":false,"error":"key"}'
  } elseif ($method -eq 'POST' -and $path -match '^/yorha/media/([a-z]+)$' -and $Keys.ContainsKey($Matches[1])) {
    $cmd = $Matches[1]
    if ($DryRun) { Write-Host "[DRY] would press: $cmd" }
    else { [YoRHaHelperNative]::Tap([byte]$Keys[$cmd]) }
    Send-Reply $cl 200 'OK' '{"ok":true}'
  } elseif ($method -eq 'POST' -and $path -eq '/yorha/stats') {
    # The latest PC reading; asking keeps the sampler awake for 30 s.
    $StatsShared.lastAsk = [DateTime]::UtcNow
    Send-Reply $cl 200 'OK' $StatsShared.json
  } elseif ($method -eq 'POST' -and $path -eq '/yorha/input' -and ($WinOpen.input -or [DateTime]::UtcNow -lt $InputGate.next)) {
    Send-Reply $cl 429 'Too Many Requests' '{"ok":false,"error":"wait"}'
  } elseif ($method -eq 'POST' -and $path -eq '/yorha/input') {
    $max = 0
    [void][int]::TryParse((Get-Query $query 'n'), [ref]$max)
    if ($max -le 0) { $max = 60 }
    $max = [Math]::Min(200, $max)
    $at = Get-AskText ((Get-Query $query 'lang').ToLowerInvariant()) (Get-Query $query 'kind')
    # Text already in the field (the title being edited): one line, at most the field's length.
    $prefill = Get-CleanName (Get-Query $query 't') $max
    if ($DryRun) { Write-Host '[DRY] opening the text box' }
    $job = [YoRHaHelperUi]::Ask($at[0], $prefill, $max, $at[1], $at[2], '', '', 180)
    Start-Window $cl 'input' $job
  } elseif ($method -eq 'POST' -and $path -eq '/yorha/apps') {
    Send-Reply $cl 200 'OK' (Get-AppsJson)
  } elseif ($method -eq 'POST' -and $path -eq '/yorha/apps/add') {
    if ($Apps.Count -ge $MaxApps) {
      Send-Reply $cl 200 'OK' '{"ok":false,"error":"full"}'
    } elseif ($WinOpen.pick -or [DateTime]::UtcNow -lt $AppGate.pickNext) {
      Send-Reply $cl 429 'Too Many Requests' '{"ok":false,"error":"wait"}'
    } else {
      if ($DryRun) { Write-Host '[DRY] opening the file window' }
      $job = Start-Picker ((Get-Query $query 'lang').ToLowerInvariant())
      Start-Window $cl 'pick' $job
    }
  } elseif ($method -eq 'POST' -and $path -eq '/yorha/apps/addweb') {
    # The page asks for the box only; the address is typed there, in the helper's own window.
    if ($Apps.Count -ge $MaxApps) {
      Send-Reply $cl 200 'OK' '{"ok":false,"error":"full"}'
    } elseif ($WinOpen.web -or [DateTime]::UtcNow -lt $AppGate.pickNext) {
      Send-Reply $cl 429 'Too Many Requests' '{"ok":false,"error":"wait"}'
    } else {
      $wt = Get-WebText ((Get-Query $query 'lang').ToLowerInvariant())
      if ($DryRun) { Write-Host '[DRY] opening the website box' }
      $job = [YoRHaHelperUi]::Ask($wt[0], '', 2048, $wt[1], $wt[2], '', '', 180, $wt[3], 40)
      Start-Window $cl 'web' $job
    }
  } elseif ($method -eq 'POST' -and $path -match '^/yorha/apps/(open|rename|move|remove|icon|autoicon|hidden)$') {
    $verb = $Matches[1]
    $entry = Find-App (Get-Query $query 'id')
    if (-not $entry) {
      Send-Reply $cl 404 'Not Found' '{"ok":false,"error":"id"}'
    } elseif ($verb -eq 'icon') {
      if ($WinOpen.pick -or [DateTime]::UtcNow -lt $AppGate.pickNext) {
        Send-Reply $cl 429 'Too Many Requests' '{"ok":false,"error":"wait"}'
      } else {
        if ($DryRun) { Write-Host '[DRY] opening the icon window' }
        $job = Start-IconPicker ((Get-Query $query 'lang').ToLowerInvariant())
        Start-Window $cl 'pick' $job
        $cl.target = $entry.id
      }
    } elseif ($verb -eq 'autoicon') {
      # Back to the automatic icon: a website's own (fetched again, at most once in 5 s per shortcut), or the one
      # Windows shows for a file.
      $now = [DateTime]::UtcNow
      if ($entry.web -and $AppGate.iconNext.ContainsKey($entry.id) -and $now -lt $AppGate.iconNext[$entry.id]) {
        Send-Reply $cl 429 'Too Many Requests' '{"ok":false,"error":"wait"}'
      } else {
        Remove-IconFile $entry.id
        if ($entry.web) {
          $AppGate.iconNext[$entry.id] = $now.AddSeconds(5)
          Start-IconFetch $entry
        }
        $fetching = if ($entry.web) { 'true' } else { 'false' }
        Send-Reply $cl 200 'OK' ('{"ok":true,"fetching":' + $fetching + '}')
      }
    } elseif ($verb -eq 'hidden') {
      # Back to a window: at once. Without a window: only once you confirm it in the helper's own box, so a page
      # holding the key cannot make a script of yours run unseen.
      if (-not (Test-Script $entry)) {
        Send-Reply $cl 400 'Bad Request' '{"ok":false,"error":"kind"}'
      } elseif ((Get-Query $query 'on') -ne '1') {
        $entry.hidden = $false
        Save-Apps
        Send-Reply $cl 200 'OK' '{"ok":true}'
      } elseif ($entry.hidden) {
        Send-Reply $cl 200 'OK' '{"ok":true}'
      } elseif ($WinOpen.confirm -or [DateTime]::UtcNow -lt $AppGate.pickNext) {
        Send-Reply $cl 429 'Too Many Requests' '{"ok":false,"error":"wait"}'
      } else {
        $lang = (Get-Query $query 'lang').ToLowerInvariant()
        $ct = $ConfirmText[$lang]
        if (-not $ct) { $ct = $ConfirmText['en'] }
        $ct = @($ct | ForEach-Object { [regex]::Unescape($_) })
        $cancel = (Get-WebText $lang)[2]
        $note = $ct[0].Replace('{file}', [IO.Path]::GetFileName($entry.path))
        if ($DryRun) { Write-Host '[DRY] asking to confirm NO WINDOW' }
        $job = [YoRHaHelperUi]::Ask(('YORHA HELPER // ' + $ct[1]), '', 0, $ct[1], $cancel, 'YoRHa Helper', $note, 90)
        Start-Window $cl 'confirm' $job
        $cl.target = $entry.id
      }
    } elseif ($verb -eq 'open') {
      if (-not $entry.web -and -not (Test-AppFile $entry.path)) {
        Send-Reply $cl 200 'OK' '{"ok":false,"error":"missing"}'
      } elseif (-not (Test-OpenGate)) {
        Send-Reply $cl 429 'Too Many Requests' '{"ok":false,"error":"wait"}'
      } elseif ($DryRun) {
        Write-Host "[DRY] would open: $($entry.name)"
        Send-Reply $cl 200 'OK' '{"ok":true}'
      } else {
        try {
          Open-App $entry
          Send-Reply $cl 200 'OK' '{"ok":true}'
        } catch {
          Send-Reply $cl 200 'OK' '{"ok":false,"error":"start"}'
        }
      }
    } elseif ($verb -eq 'rename') {
      $name = Get-CleanName (Get-Query $query 'name') 40
      if (-not $name) {
        Send-Reply $cl 400 'Bad Request' '{"ok":false,"error":"name"}'
      } else {
        $entry.name = $name
        Save-Apps
        Send-Reply $cl 200 'OK' '{"ok":true}'
      }
    } elseif ($verb -eq 'move') {
      $to = -1
      if (-not [int]::TryParse((Get-Query $query 'to'), [ref]$to)) {
        Send-Reply $cl 400 'Bad Request' '{"ok":false,"error":"to"}'
      } else {
        $to = [Math]::Max(0, [Math]::Min($Apps.Count - 1, $to))
        [void]$Apps.Remove($entry)
        $Apps.Insert($to, $entry)
        Save-Apps
        Send-Reply $cl 200 'OK' '{"ok":true}'
      }
    } else {
      [void]$Apps.Remove($entry)
      $IconCache.Remove($entry.path)
      try { Remove-IconFile $entry.id } catch { }
      Save-Apps
      if ($DryRun) { Write-Host "[DRY] removed a shortcut: $($entry.name)" }
      Send-Reply $cl 200 'OK' '{"ok":true}'
    }
  } elseif ($method -eq 'POST' -and $path -eq '/yorha/unpair') {
    [void]$Paired.Remove($key.Trim().ToLowerInvariant())
    if ($Paired.Count) { [IO.File]::WriteAllLines($KeyFile, $Paired.ToArray()) }
    elseif (Test-Path -LiteralPath $KeyFile) { Remove-Item -LiteralPath $KeyFile -Force }
    Send-Reply $cl 200 'OK' '{"ok":true}'
  } else {
    Send-Reply $cl 404 'Not Found' '{"ok":false}'
  }
}

# The connection has data (or hung up) while it is still sending its headers.
function Read-Head($cl) {
  $n = $cl.sock.Receive($cl.buf, $cl.len, $cl.buf.Length - $cl.len, [System.Net.Sockets.SocketFlags]::None)
  if ($n -le 0) { Close-Client $cl; return }
  $cl.len += $n
  $end = [YoRHaHelperHttp]::HeadEnd($cl.buf, $cl.len)
  if ($end -gt 0) {
    Invoke-Request $cl $end
    if ($cl.state -ne 'window') { Close-Client $cl }
  } elseif ($cl.len -ge $cl.buf.Length) {
    Send-Reply $cl 400 'Bad Request' '{"ok":false,"error":"headers"}'
    Close-Client $cl
  }
}

# The connection of an open window is readable: the page hung up (nothing to read), or it sent a request
# body, which is read and ignored (past 64 KB it counts as hung up).
function Watch-Window($cl) {
  $gone = $cl.sock.Available -le 0
  if (-not $gone) {
    $n = $cl.sock.Receive($Scratch)
    $cl.drained += $n
    $gone = $n -le 0 -or $cl.drained -gt 65536
  }
  if ($gone) {
    if ($DryRun) { Write-Host "[DRY] the page hung up; closing the $($cl.kind) window" }
    Stop-Window $cl
  }
}

function Receive-Clients {
  for ($n = 0; $n -lt 32 -and $listener.Pending(); $n++) {
    $sock = $listener.AcceptSocket()
    $half = @($Clients | Where-Object { $_.state -eq 'head' })
    if ($half.Count -ge $MaxHalf) { Close-Client $half[0] }
    $Clients.Add((New-Client $sock))
  }
}

# ---------- PC stats (version 6; idea and first version by SmolinskiP) ----------
# A background runspace reads processor, memory, graphics, disk, network and temperature from Windows
# performance counters (and nvidia-smi on NVIDIA cards), but only while a paired page asked for them in the
# last 30 s; otherwise it sleeps. POST /yorha/stats returns the latest reading. Nothing leaves this PC.

# Graphics adapters from DXGI: the real name and memory size of each card, the LUID the performance counters
# use for it, and no software renderer (Microsoft Basic Render Driver also has GPU counters).
# Temperature (version 7) comes from the graphics driver through Windows (D3DKMT adapter perf data, Task
# Manager's own source), so it works for any maker whose driver reports it: AMD, Intel Arc and NVIDIA.
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class YoRHaHelperGpu {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
  struct Desc1 {
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string Description;
    public uint VendorId;
    public uint DeviceId;
    public uint SubSysId;
    public uint Revision;
    public UIntPtr DedicatedVideoMemory;
    public UIntPtr DedicatedSystemMemory;
    public UIntPtr SharedSystemMemory;
    public uint LuidLow;
    public int LuidHigh;
    public uint Flags;
  }

  // Only the methods called here have real signatures; the others hold their places in the vtable.
  [ComImport, Guid("29038f61-3839-4626-91fd-086879011a05"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAdapter1 {
    void SetPrivateData(); void SetPrivateDataInterface(); void GetPrivateData(); void GetParent();
    void EnumOutputs(); void GetDesc(); void CheckInterfaceSupport();
    [PreserveSig] int GetDesc1(out Desc1 desc);
  }

  [ComImport, Guid("770aae78-f26f-4dba-a829-253c83d1b387"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IFactory1 {
    void SetPrivateData(); void SetPrivateDataInterface(); void GetPrivateData(); void GetParent();
    void EnumAdapters(); void MakeWindowAssociation(); void GetWindowAssociation(); void CreateSwapChain();
    void CreateSoftwareAdapter();
    [PreserveSig] int EnumAdapters1(uint index, out IAdapter1 adapter);
  }

  [DllImport("dxgi.dll")]
  static extern int CreateDXGIFactory1([In] ref Guid riid, [MarshalAs(UnmanagedType.Interface)] out IFactory1 factory);

  [StructLayout(LayoutKind.Sequential)]
  struct OpenLuid { public uint LuidLow; public int LuidHigh; public uint Handle; }

  [StructLayout(LayoutKind.Sequential)]
  struct QueryInfo { public uint Handle; public int Type; public IntPtr Data; public uint Size; }

  // D3DKMT_ADAPTER_PERFDATA (d3dkmthk.h); only Temperature is used.
  [StructLayout(LayoutKind.Sequential)]
  struct PerfData {
    public uint PhysicalAdapterIndex;
    public ulong MemoryFrequency;
    public ulong MaxMemoryFrequency;
    public ulong MaxMemoryFrequencyOC;
    public ulong MemoryBandwidth;
    public ulong PCIEBandwidth;
    public uint FanRPM;
    public uint Power;
    public uint Temperature; // tenths of a degree Celsius
    public byte PowerStateOverride;
  }

  [DllImport("gdi32.dll")] static extern int D3DKMTOpenAdapterFromLuid(ref OpenLuid o);
  [DllImport("gdi32.dll")] static extern int D3DKMTQueryAdapterInfo(ref QueryInfo q);
  [DllImport("gdi32.dll")] static extern int D3DKMTCloseAdapter(ref uint handle);

  public class Adapter {
    public string Name;
    public string Luid;
    public uint LuidLow;
    public int LuidHigh;
    public uint Vendor;
    public ulong Vram;
    public ulong Shared;
  }

  // The card's temperature in degrees Celsius, or NaN when its driver reports none (most integrated
  // graphics, older drivers, Windows before 10 2004).
  public static double Temperature(Adapter a) {
    OpenLuid o = new OpenLuid();
    o.LuidLow = a.LuidLow;
    o.LuidHigh = a.LuidHigh;
    if (D3DKMTOpenAdapterFromLuid(ref o) != 0) return double.NaN;
    int size = Marshal.SizeOf(typeof(PerfData));
    IntPtr buf = Marshal.AllocHGlobal(size);
    try {
      Marshal.StructureToPtr(new PerfData(), buf, false);
      QueryInfo q = new QueryInfo();
      q.Handle = o.Handle;
      q.Type = 62; // KMTQAITYPE_ADAPTERPERFDATA
      q.Data = buf;
      q.Size = (uint)size;
      if (D3DKMTQueryAdapterInfo(ref q) != 0) return double.NaN;
      PerfData p = (PerfData)Marshal.PtrToStructure(buf, typeof(PerfData));
      // 0 means "no sensor"; anything past 150 C is not a real reading.
      if (p.Temperature == 0 || p.Temperature > 1500) return double.NaN;
      return p.Temperature / 10.0;
    } finally {
      Marshal.FreeHGlobal(buf);
      uint h = o.Handle;
      D3DKMTCloseAdapter(ref h);
    }
  }

  public static List<Adapter> List() {
    List<Adapter> list = new List<Adapter>();
    Guid iid = new Guid("770aae78-f26f-4dba-a829-253c83d1b387");
    IFactory1 f = null;
    if (CreateDXGIFactory1(ref iid, out f) != 0 || f == null) return list;
    try {
      for (uint i = 0; i < 16; i++) {
        IAdapter1 a = null;
        if (f.EnumAdapters1(i, out a) != 0 || a == null) break;
        try {
          Desc1 d;
          if (a.GetDesc1(out d) == 0 && (d.Flags & 2) == 0) { // 2 = DXGI_ADAPTER_FLAG_SOFTWARE
            Adapter x = new Adapter();
            x.Name = (d.Description ?? "").Trim();
            x.Luid = string.Format("luid_0x{0:X8}_0x{1:X8}", unchecked((uint)d.LuidHigh), d.LuidLow);
            x.LuidLow = d.LuidLow;
            x.LuidHigh = d.LuidHigh;
            x.Vendor = d.VendorId;
            x.Vram = d.DedicatedVideoMemory.ToUInt64();
            x.Shared = d.SharedSystemMemory.ToUInt64();
            list.Add(x);
          }
        } finally { Marshal.ReleaseComObject(a); }
      }
    } finally { Marshal.ReleaseComObject(f); }
    return list;
  }
}
'@

$StatsIdle = '{"ok":false,"warming":true}'
$StatsShared = [hashtable]::Synchronized(@{ json = $StatsIdle; lastAsk = [DateTime]::MinValue; quit = $false })
$StatsScript = {
  param($S, $idle)
  $ErrorActionPreference = 'SilentlyContinue'
  $inv = [Globalization.CultureInfo]::InvariantCulture
  function Num($v, [int]$d) { if ($null -eq $v -or [double]::IsNaN([double]$v)) { return 'null' }; return ([math]::Round([double]$v, $d)).ToString($inv) }
  function Str($s) { return '"' + (([string]$s).Trim() -replace '\\', '\\' -replace '"', '\"' -replace '[\x00-\x1f]', ' ') + '"' }
  function Pct($v) { if ($null -eq $v) { return $null }; return [math]::Max(0, [math]::Min(100, [double]$v)) }
  function Dbl($x) { $o = 0.0; if ([double]::TryParse(([string]$x).Trim(), [Globalization.NumberStyles]::Float, $inv, [ref]$o)) { return $o }; return $null }

  $cpuName = ''; $memTotal = 0.0
  try { $cpuName = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name.Trim() } catch {}
  try { $memTotal = [double](Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory } catch {}
  $cpu = $null
  try { $cpu = New-Object Diagnostics.PerformanceCounter('Processor Information', '% Processor Utility', '_Total'); [void]$cpu.NextValue() }
  catch { try { $cpu = New-Object Diagnostics.PerformanceCounter('Processor', '% Processor Time', '_Total'); [void]$cpu.NextValue() } catch { $cpu = $null } }
  $mem = $null; try { $mem = New-Object Diagnostics.PerformanceCounter('Memory', 'Available Bytes'); [void]$mem.NextValue() } catch {}
  $dsk = $null; try { $dsk = New-Object Diagnostics.PerformanceCounter('PhysicalDisk', '% Idle Time', '_Total'); [void]$dsk.NextValue() } catch {}
  $upc = $null; try { $upc = New-Object Diagnostics.PerformanceCounter('System', 'System Up Time'); [void]$upc.NextValue() } catch {}
  $catNet = $null; try { $catNet = New-Object Diagnostics.PerformanceCounterCategory('Network Interface') } catch {}
  $catGpu = $null; try { $catGpu = New-Object Diagnostics.PerformanceCounterCategory('GPU Engine') } catch {}
  $catGmem = $null; try { $catGmem = New-Object Diagnostics.PerformanceCounterCategory('GPU Adapter Memory') } catch {}
  $catTz = $null; try { $catTz = New-Object Diagnostics.PerformanceCounterCategory('Thermal Zone Information') } catch {}
  $smi = $null; try { $smi = (Get-Command nvidia-smi -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source } catch {}

  function Snap($cat, [string[]]$names) {
    $out = @{}
    if (-not $cat) { return $out }
    try {
      $d = $cat.ReadCategory()
      foreach ($n in $names) {
        $h = @{}
        $col = $d[$n]
        if ($col) { foreach ($v in $col.Values) { $h[$v.InstanceName] = $v.Sample } }
        $out[$n] = $h
      }
    } catch {}
    return $out
  }
  function Rate($prev, $cur, [string]$n) {
    $r = @{}
    if (-not $prev -or -not $prev[$n] -or -not $cur[$n]) { return $r }
    foreach ($k in $cur[$n].Keys) {
      if ($prev[$n].ContainsKey($k)) {
        try { $r[$k] = [Diagnostics.CounterSample]::Calculate($prev[$n][$k], $cur[$n][$k]) } catch {}
      }
    }
    return $r
  }

  $prevNet = $null; $prevGpu = $null; $drives = '[]'; $adapters = @(); $nv = @(); $tick = 0; $wasIdle = $true
  while (-not $S.quit) {
    if (([DateTime]::UtcNow - $S.lastAsk).TotalSeconds -gt 30) {
      # Nobody is looking: forget the last reading, so a later ask never gets an old one.
      if (-not $wasIdle) { $S.json = $idle }
      $wasIdle = $true
      Start-Sleep -Milliseconds 500
      continue
    }
    try {
      if ($wasIdle) {
        # Fresh baselines, so the first reading after a pause is not an average over the pause.
        $prevNet = Snap $catNet @('Bytes Received/sec', 'Bytes Sent/sec')
        $prevGpu = Snap $catGpu @('Utilization Percentage')
        if ($cpu) { [void]$cpu.NextValue() }
        if ($dsk) { [void]$dsk.NextValue() }
        $wasIdle = $false
        $tick = 0
        Start-Sleep -Milliseconds 1000
      }

      $parts = New-Object System.Collections.Generic.List[string]
      $parts.Add('"ok":true')

      $cpuPct = $null; if ($cpu) { try { $cpuPct = Pct $cpu.NextValue() } catch {} }
      $parts.Add('"cpu":{"name":' + (Str $cpuName) + ',"load":' + (Num $cpuPct 1) + ',"cores":' + [Environment]::ProcessorCount + '}')

      $avail = $null; if ($mem) { try { $avail = [double]$mem.NextValue() } catch {} }
      $used = if ($memTotal -gt 0 -and $null -ne $avail) { $memTotal - $avail } else { $null }
      $parts.Add('"mem":{"used":' + (Num $used 0) + ',"total":' + (Num $memTotal 0) + '}')

      # Drives and the adapter list change rarely: every 30 s.
      $busy = $null; if ($dsk) { try { $busy = Pct (100 - $dsk.NextValue()) } catch {} }
      if ($tick % 15 -eq 0) {
        $dl = @()
        foreach ($dr in [IO.DriveInfo]::GetDrives()) {
          try {
            if ($dr.IsReady -and $dr.DriveType -eq 'Fixed') {
              $dl += '{"name":' + (Str $dr.Name.TrimEnd('\')) + ',"label":' + (Str $dr.VolumeLabel) + ',"used":' + (Num ($dr.TotalSize - $dr.AvailableFreeSpace) 0) + ',"total":' + (Num $dr.TotalSize 0) + '}'
            }
          } catch {}
        }
        $drives = '[' + ($dl -join ',') + ']'
        try { $adapters = @([YoRHaHelperGpu]::List() | Sort-Object { -[double]$_.Vram } | Select-Object -First 4) } catch { $adapters = @() }
      }
      $parts.Add('"disk":{"busy":' + (Num $busy 1) + ',"drives":' + $drives + '}')

      $curNet = Snap $catNet @('Bytes Received/sec', 'Bytes Sent/sec')
      $rx = 0.0; $tx = 0.0
      foreach ($v in (Rate $prevNet $curNet 'Bytes Received/sec').Values) { $rx += $v }
      foreach ($v in (Rate $prevNet $curNet 'Bytes Sent/sec').Values) { $tx += $v }
      $prevNet = $curNet
      $parts.Add('"net":{"down":' + (Num $rx 0) + ',"up":' + (Num $tx 0) + '}')

      # GPU load per adapter: sum over processes per engine type, then the busiest engine type
      # (the same way Task Manager does it).
      $curGpu = Snap $catGpu @('Utilization Percentage')
      $eng = @{}
      foreach ($e in (Rate $prevGpu $curGpu 'Utilization Percentage').GetEnumerator()) {
        if ($e.Key -match '(luid_0x[0-9a-fA-F]+_0x[0-9a-fA-F]+).*engtype_(.+)$') {
          $key = $Matches[1] + '|' + $Matches[2]
          $eng[$key] = [double]$eng[$key] + [double]$e.Value
        }
      }
      $prevGpu = $curGpu
      $load = @{}
      foreach ($e in $eng.GetEnumerator()) {
        $l = $e.Key.Split('|')[0]
        if (-not $load.ContainsKey($l) -or $e.Value -gt $load[$l]) { $load[$l] = $e.Value }
      }
      $vram = @{}; $svram = @{}
      $gm = Snap $catGmem @('Dedicated Usage', 'Shared Usage')
      foreach ($c in @(@('Dedicated Usage', $vram), @('Shared Usage', $svram))) {
        $h = $c[1]
        if ($gm[$c[0]]) {
          foreach ($e in $gm[$c[0]].GetEnumerator()) {
            if ($e.Key -match '(luid_0x[0-9a-fA-F]+_0x[0-9a-fA-F]+)') { $h[$Matches[1]] = [double]$h[$Matches[1]] + [double]$e.Value.RawValue }
          }
        }
      }
      # nvidia-smi starts a program each time (60-300 ms), so temperature and power are read every 6 s.
      $nvCards = @($adapters | Where-Object { $_.Vendor -eq 0x10DE })
      if ($smi -and $nvCards.Count -and $tick % 3 -eq 0) {
        try {
          $rows = @(& $smi --query-gpu=name,temperature.gpu,power.draw --format=csv,noheader,nounits 2>$null)
          $nv = @(foreach ($line in $rows) { $f = ([string]$line) -split ',\s*'; if ($f.Count -ge 3) { @{ name = $f[0].Trim(); temp = (Dbl $f[1]); power = (Dbl $f[2]) } } })
        } catch { $nv = @() }
      }
      $gpus = @()
      $taken = @{}
      foreach ($a in $adapters) {
        $t = $null; $p = $null
        if ($a.Vendor -eq 0x10DE -and $nv.Count) {
          # The nvidia-smi row with the same name (several cards: the first one not used yet).
          $row = $null
          for ($i = 0; $i -lt $nv.Count; $i++) { if (-not $taken[$i] -and $nv[$i].name -eq $a.Name) { $row = $i; break } }
          if ($null -eq $row) { for ($i = 0; $i -lt $nv.Count; $i++) { if (-not $taken[$i]) { $row = $i; break } } }
          if ($null -ne $row) { $taken[$row] = $true; $t = $nv[$row].temp; $p = $nv[$row].power }
        }
        # The driver's own temperature (any maker, fresh every reading); nvidia-smi's stays as the fallback.
        try { $k = [YoRHaHelperGpu]::Temperature($a); if (-not [double]::IsNaN($k)) { $t = $k } } catch {}
        $gl = if ($load.ContainsKey($a.Luid)) { Pct $load[$a.Luid] } else { $null }
        $gv = if ($vram.ContainsKey($a.Luid)) { $vram[$a.Luid] } else { $null }
        $vt = if ($a.Vram -gt 0) { [double]$a.Vram } else { $null }
        # Integrated graphics (Intel, AMD APUs) have little or no memory of their own (Intel reports 128 MB)
        # and work in shared system memory, so count both, like Task Manager's "GPU memory".
        if ($a.Vram -lt 1GB -and $a.Shared -gt 0) {
          if ($vram.ContainsKey($a.Luid) -or $svram.ContainsKey($a.Luid)) { $gv = [double]$vram[$a.Luid] + [double]$svram[$a.Luid] }
          $vt = [double]$a.Vram + [double]$a.Shared
        }
        $gpus += '{"name":' + (Str $a.Name) + ',"load":' + (Num $gl 0) + ',"temp":' + (Num $t 0) + ',"vram":' + (Num $gv 0) +
          ',"vramTotal":' + (Num $vt 0) + ',"power":' + (Num $p 1) + '}'
      }
      $parts.Add('"gpus":[' + ($gpus -join ',') + ']')

      $temp = $null
      $tz = Snap $catTz @('Temperature')
      if ($tz['Temperature']) { foreach ($v in $tz['Temperature'].Values) { $c = [double]$v.RawValue - 273.15; if ($c -gt -50 -and $c -lt 150 -and ($null -eq $temp -or $c -gt $temp)) { $temp = $c } } }
      $parts.Add('"temp":' + (Num $temp 0))

      $up = $null; if ($upc) { try { $up = $upc.NextValue() } catch {} }
      $parts.Add('"uptime":' + (Num $up 0))
      $parts.Add('"time":' + [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds())

      $S.json = '{' + ($parts -join ',') + '}'
    } catch {
      # One bad reading must not end the sampler; the page sees the old reading age and greys it out.
    }
    $tick++
    Start-Sleep -Milliseconds 2000
  }
}

$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $Port)
try {
  $listener.Start()
} catch {
  Write-Host "[ERROR] Port $Port is busy. Is $App already running? (Use -Stop to stop it.)"
  exit 1
}
# Accepting never waits: a connection that is gone again before it is accepted cannot hold the loop.
$listener.Server.Blocking = $false
Write-Host "[OK] $App $Version is running on this PC only (127.0.0.1:$Port). Nothing is logged or sent anywhere."
Write-Host "[INFO] Paired wallpapers: $($Paired.Count). Pair one in the wallpaper: SYSTEM > YORHA HELPER > PAIR."
Write-Host "[INFO] Shortcuts: $($Apps.Count) (add them in the wallpaper: APPS > ADD SHORTCUT)."
if ($DryRun) { Write-Host '[INFO] Dry run: media keys are not pressed and programs are not opened; actions are shown here instead.' }
Write-Host 'Leave this window open, or close it to stop.'

# The PC stats sampler (asleep until a paired wallpaper shows its readings).
$statsPs = [powershell]::Create()
$statsPs.Runspace = [runspacefactory]::CreateRunspace()
$statsPs.Runspace.Open()
[void]$statsPs.AddScript($StatsScript).AddArgument($StatsShared).AddArgument($StatsIdle)
[void]$statsPs.BeginInvoke()

$script:running = $true
while ($script:running) {
  # Windows that closed (or are stuck), and connections too slow to send their headers.
  $now = [DateTime]::UtcNow
  foreach ($cl in $Clients.ToArray()) { # (never @($Clients): PowerShell 5.1 throws on @() of a List[object])
    try {
      if ($cl.state -eq 'window') {
        if ($cl.job.Done) { Complete-Window $cl $false }
        elseif (($now - $cl.opened).TotalMinutes -ge $WindowMinutes) { $cl.job.Cancel(); Complete-Window $cl $true }
      } elseif ($cl.state -eq 'head' -and ($now - $cl.since).TotalSeconds -ge $HeadSeconds) {
        Close-Client $cl
      }
    } catch {
      Close-Client $cl
    }
  }
  for ($i = $Clients.Count - 1; $i -ge 0; $i--) { if ($Clients[$i].state -eq 'closed') { $Clients.RemoveAt($i) } }

  # Wait for a new connection or data (or a hang-up); briefly while windows or connections are open.
  $socks = New-Object System.Collections.Generic.List[System.Net.Sockets.Socket]
  $owners = New-Object System.Collections.Generic.List[object]
  $socks.Add($listener.Server)
  $owners.Add($null)
  foreach ($cl in $Clients) {
    if ($cl.sock) {
      $socks.Add($cl.sock)
      $owners.Add($cl)
    }
  }
  $wait = if ($Clients.Count) { 100000 } else { 1000000 }
  $ready = $null
  try { $ready = [YoRHaHelperHttp]::Ready($socks.ToArray(), $wait) } catch { $ready = $null }
  if ($null -eq $ready) {
    # A socket that broke between the checks: drop it rather than fail on it every time.
    foreach ($cl in $Clients.ToArray()) {
      if ($cl.sock) {
        try { [void]$cl.sock.Available } catch { if ($cl.state -eq 'window') { Stop-Window $cl } else { Close-Client $cl } }
      }
    }
    Start-Sleep -Milliseconds 100
    $ready = @()
  }
  foreach ($r in $ready) {
    if ($r -eq 0) {
      try { Receive-Clients } catch { }
      continue
    }
    $cl = $owners[$r]
    if (-not $cl.sock) { continue } # closed earlier in this round (dropped as the oldest)
    try {
      if ($cl.state -eq 'head') { Read-Head $cl }
      elseif ($cl.state -eq 'window') { Watch-Window $cl }
    } catch {
      # A client that hung up or sent garbage, or a request that failed to save. A window it opened still
      # closes and completes normally.
      if ($cl.state -eq 'window') { Stop-Window $cl }
      else {
        Send-Reply $cl 500 'Internal Server Error' '{"ok":false,"error":"helper"}'
        Close-Client $cl
      }
    }
  }
}
foreach ($cl in $Clients.ToArray()) { if ($cl.job) { $cl.job.Cancel() }; Close-Socket $cl }
$StatsShared.quit = $true
$listener.Stop()
Write-Host "[OK] $App stopped."
