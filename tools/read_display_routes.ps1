# Read the current Windows desktop topology. Never print device interface paths.
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
    throw 'This check requires a local Windows desktop.'
}

if (-not ('DisplayRouteReport' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;

public static class DisplayRouteReport {
    const uint QDC_ONLY_ACTIVE_PATHS = 2;
    const uint GET_ADAPTER_NAME = 4;
    const int ERROR_INSUFFICIENT_BUFFER = 122;

    [StructLayout(LayoutKind.Sequential)]
    struct Luid { public uint Low; public int High; }
    [StructLayout(LayoutKind.Sequential)]
    struct Source { public Luid Adapter; public uint Id, ModeIndex, Status; }
    [StructLayout(LayoutKind.Sequential)]
    struct Target {
        public Luid Adapter;
        public uint Id, ModeIndex, Technology, Rotation, Scaling;
        public uint RefreshNumerator, RefreshDenominator, Scanline;
        public int Available;
        public uint Status;
    }
    [StructLayout(LayoutKind.Sequential)]
    struct Path { public Source Source; public Target Target; public uint Flags; }
    // QueryDisplayConfig requires a DISPLAYCONFIG_MODE_INFO buffer even when unused.
    [StructLayout(LayoutKind.Sequential, Size = 64)]
    struct Mode { }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct AdapterName {
        public uint Type, Size;
        public Luid Adapter;
        public uint Id;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DevicePath;
    }

    [DllImport("user32.dll")]
    static extern int GetDisplayConfigBufferSizes(uint flags, out uint paths, out uint modes);
    [DllImport("user32.dll")]
    static extern int QueryDisplayConfig(uint flags, ref uint pathCount, [Out] Path[] paths,
        ref uint modeCount, [Out] Mode[] modes, IntPtr topology);
    [DllImport("user32.dll")]
    static extern int DisplayConfigGetDeviceInfo(ref AdapterName name);

    public class Route {
        public string SourcePciId, TargetPciId;
        public uint OutputTechnology;
        public double? RefreshHz;
        public bool TargetAvailable;
    }

    static void Check(int status, string api) {
        if (status != 0) throw new Win32Exception(status, api + " failed (Win32 " + status + ")");
    }

    static string PciId(Luid adapter) {
        var name = new AdapterName { Type = GET_ADAPTER_NAME,
            Size = (uint)Marshal.SizeOf(typeof(AdapterName)), Adapter = adapter };
        Check(DisplayConfigGetDeviceInfo(ref name), "DisplayConfigGetDeviceInfo");
        var id = Regex.Match(name.DevicePath ?? "", @"PCI#VEN_([0-9a-f]{4})&DEV_([0-9a-f]{4})",
            RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);
        if (!id.Success) return null;
        return (id.Groups[1].Value + ":" + id.Groups[2].Value).ToLowerInvariant();
    }

    public static Route[] Read() {
        if (Marshal.SizeOf(typeof(Path)) != 72 || Marshal.SizeOf(typeof(Mode)) != 64 ||
            Marshal.SizeOf(typeof(AdapterName)) != 276)
            throw new InvalidOperationException("Unexpected display API layout.");

        // Displays can be attached or removed between sizing and reading the buffers.
        for (int attempt = 0; attempt < 4; attempt++) {
            uint pathCount, modeCount;
            Check(GetDisplayConfigBufferSizes(QDC_ONLY_ACTIVE_PATHS, out pathCount, out modeCount),
                "GetDisplayConfigBufferSizes");
            if (pathCount == 0) return new Route[0];
            var paths = new Path[pathCount];
            var modes = new Mode[modeCount];
            int status = QueryDisplayConfig(QDC_ONLY_ACTIVE_PATHS, ref pathCount, paths,
                ref modeCount, modes, IntPtr.Zero);
            if (status == ERROR_INSUFFICIENT_BUFFER) continue;
            Check(status, "QueryDisplayConfig");

            var routes = new Route[pathCount];
            for (int i = 0; i < pathCount; i++) {
                Target target = paths[i].Target;
                routes[i] = new Route {
                    SourcePciId = PciId(paths[i].Source.Adapter),
                    TargetPciId = PciId(target.Adapter),
                    OutputTechnology = target.Technology,
                    RefreshHz = target.RefreshDenominator == 0 ? (double?)null :
                        (double)target.RefreshNumerator / target.RefreshDenominator,
                    TargetAvailable = target.Available != 0
                };
            }
            return routes;
        }
        throw new InvalidOperationException("Display topology kept changing. Retry later.");
    }
}
'@
}

ConvertTo-Json -InputObject @([DisplayRouteReport]::Read()) -Depth 3
