param(
    [ValidateSet("list", "set")]
    [string]$Action = "list",
    [ValidateSet("input", "output")]
    [string]$Kind,
    [string]$Id,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public enum AudioDataFlow { Render = 0, Capture = 1, All = 2 }
public enum AudioRole { Console = 0, Multimedia = 1, Communications = 2 }

[ComImport]
[Guid("D666063F-1587-4E43-81F1-B948E807363F")]
[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IMMDevice
{
    [PreserveSig] int Activate(ref Guid iid, int clsCtx, IntPtr activationParams, out IntPtr instance);
    [PreserveSig] int OpenPropertyStore(int access, out IntPtr properties);
    [PreserveSig] int GetId([MarshalAs(UnmanagedType.LPWStr)] out string id);
    [PreserveSig] int GetState(out int state);
}

[ComImport]
[Guid("A95664D2-9614-4F35-A746-DE8DB63617E6")]
[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IMMDeviceEnumerator
{
    [PreserveSig] int EnumAudioEndpoints(AudioDataFlow flow, int stateMask, out IntPtr devices);
    [PreserveSig] int GetDefaultAudioEndpoint(AudioDataFlow flow, AudioRole role, out IMMDevice endpoint);
    [PreserveSig] int GetDevice([MarshalAs(UnmanagedType.LPWStr)] string id, out IMMDevice endpoint);
    [PreserveSig] int RegisterEndpointNotificationCallback(IntPtr client);
    [PreserveSig] int UnregisterEndpointNotificationCallback(IntPtr client);
}

[ComImport]
[Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
public class MMDeviceEnumeratorComObject { }

[ComImport]
[Guid("F8679F50-850A-41CF-9C72-430F290290C8")]
[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IPolicyConfig
{
    [PreserveSig] int GetMixFormat(string deviceId, out IntPtr format);
    [PreserveSig] int GetDeviceFormat(string deviceId, int defaultFormat, out IntPtr format);
    [PreserveSig] int ResetDeviceFormat(string deviceId);
    [PreserveSig] int SetDeviceFormat(string deviceId, IntPtr endpointFormat, IntPtr mixFormat);
    [PreserveSig] int GetProcessingPeriod(string deviceId, int defaultPeriod, out long period, out long minimumPeriod);
    [PreserveSig] int SetProcessingPeriod(string deviceId, ref long period);
    [PreserveSig] int GetShareMode(string deviceId, IntPtr mode);
    [PreserveSig] int SetShareMode(string deviceId, IntPtr mode);
    [PreserveSig] int GetPropertyValue(string deviceId, IntPtr key, IntPtr value);
    [PreserveSig] int SetPropertyValue(string deviceId, IntPtr key, IntPtr value);
    [PreserveSig] int SetDefaultEndpoint([MarshalAs(UnmanagedType.LPWStr)] string deviceId, AudioRole role);
    [PreserveSig] int SetEndpointVisibility(string deviceId, int visible);
}

[ComImport]
[Guid("870AF99C-171D-4F9E-AF0D-E63DF40C2BC9")]
public class PolicyConfigClient { }

public static class Grid4x3AudioApi
{
    public static string DefaultEndpointId(AudioDataFlow flow, AudioRole role)
    {
        var enumerator = (IMMDeviceEnumerator)new MMDeviceEnumeratorComObject();
        IMMDevice endpoint;
        Marshal.ThrowExceptionForHR(enumerator.GetDefaultAudioEndpoint(flow, role, out endpoint));
        string id;
        Marshal.ThrowExceptionForHR(endpoint.GetId(out id));
        return id;
    }

    public static void SetDefaultEndpoint(string id)
    {
        var policy = (IPolicyConfig)new PolicyConfigClient();
        foreach (AudioRole role in Enum.GetValues(typeof(AudioRole)))
        {
            Marshal.ThrowExceptionForHR(policy.SetDefaultEndpoint(id, role));
        }
    }
}
'@

function Get-Grid4x3AudioSnapshot {
    $endpointPrefix = "SWD\MMDEVAPI\"
    $endpoints = @(
        Get-PnpDevice -Class AudioEndpoint |
            Where-Object {
                $_.Status -eq "OK" -and
                $_.InstanceId.StartsWith(
                    $endpointPrefix,
                    [StringComparison]::OrdinalIgnoreCase
                )
            } |
            ForEach-Object {
                $endpointId = $_.InstanceId.Substring($endpointPrefix.Length)
                $endpointKind = if ($endpointId.StartsWith("{0.0.1.")) {
                    "input"
                } elseif ($endpointId.StartsWith("{0.0.0.")) {
                    "output"
                } else {
                    $null
                }
                if ($endpointKind) {
                    [ordered]@{
                        id = $endpointId
                        kind = $endpointKind
                        name = $_.FriendlyName
                        status = $_.Status
                    }
                }
            } |
            Sort-Object kind, name
    )

    $defaults = [ordered]@{}
    foreach ($entry in @(
        @{ kind = "input"; flow = [AudioDataFlow]::Capture },
        @{ kind = "output"; flow = [AudioDataFlow]::Render }
    )) {
        $defaults[$entry.kind] = [ordered]@{}
        foreach ($role in [AudioRole].GetEnumValues()) {
            $defaults[$entry.kind][$role.ToString().ToLowerInvariant()] =
                [Grid4x3AudioApi]::DefaultEndpointId($entry.flow, $role)
        }
    }

    [ordered]@{
        endpoints = $endpoints
        defaults = $defaults
    }
}

try {
    if ($Action -eq "list") {
        Get-Grid4x3AudioSnapshot | ConvertTo-Json -Compress -Depth 6
        exit 0
    }

    if (-not $Kind -or -not $Id) {
        throw "set requires both -Kind and -Id"
    }

    $before = Get-Grid4x3AudioSnapshot
    $target = $before.endpoints |
        Where-Object {
            $_.kind -eq $Kind -and
            $_.id.Equals($Id, [StringComparison]::OrdinalIgnoreCase)
        } |
        Select-Object -First 1
    if (-not $target) {
        throw "the selected $Kind endpoint is not active"
    }

    if (-not $DryRun) {
        [Grid4x3AudioApi]::SetDefaultEndpoint($target.id)
        Start-Sleep -Milliseconds 150
    }

    [ordered]@{
        action = "set"
        kind = $Kind
        id = $target.id
        name = $target.name
        dry_run = [bool]$DryRun
        snapshot = if ($DryRun) { $before } else { Get-Grid4x3AudioSnapshot }
    } | ConvertTo-Json -Compress -Depth 7
} catch {
    Write-Error "grid4x3 audio backend: $($_.Exception.Message)"
    exit 1
}
