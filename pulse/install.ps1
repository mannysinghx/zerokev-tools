# ZeroKEV Pulse installer for Windows (Windows PowerShell 5.1 and PowerShell 7).
#
#   irm https://zerokev.com/pulse/install.ps1 | iex
#
# Downloads the current Pulse release for this computer, checks its SHA-256
# against the published checksum list (and refuses to install if it does not
# match), and installs it as pulse.exe.
#
# Where it goes:
#   $env:PULSE_INSTALL_DIR                         if set
#   $env:LOCALAPPDATA\Programs\ZeroKEV\Pulse    otherwise
# That folder is added to your user Path (not the system Path) if it is missing.
# No administrator rights are needed.
#
# Everything runs inside one script block, so nothing is left behind in your
# PowerShell session except the updated $env:Path, and an error never closes
# the window.

& {
    Set-StrictMode -Version 2.0
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'   # the progress bar makes downloads very slow on 5.1

    $PulsePage = 'https://zerokev.com/free-tools/pulse'
    $PulseBase = 'https://zerokev.com/download/pulse'
    $UseColour = -not [Console]::IsOutputRedirected

    function Write-PulseLine([string]$Text, [string]$Colour) {
        if ($UseColour -and $Colour) {
            Write-Host $Text -ForegroundColor $Colour
        } else {
            Write-Host $Text
        }
    }

    function Get-PulseArch {
        # A 32-bit PowerShell on 64-bit Windows reports x86 in PROCESSOR_ARCHITECTURE
        # and the real one in PROCESSOR_ARCHITEW6432.
        $arch = $env:PROCESSOR_ARCHITEW6432
        if (-not $arch) { $arch = $env:PROCESSOR_ARCHITECTURE }
        if (-not $arch) { $arch = '' }
        switch ($arch.ToUpperInvariant()) {
            'AMD64' { return 'amd64' }
            'X64'   { return 'amd64' }
            'ARM64' { return 'arm64' }
            'X86'   { throw "Pulse needs 64-bit Windows (x64 or ARM64); this is 32-bit Windows. See $PulsePage" }
            default { throw "No Pulse build for this processor ('$arch'). Builds exist for x64 and ARM64; see $PulsePage" }
        }
    }

    function Get-PulseExpectedHash([string]$ChecksumText, [string]$FileName) {
        foreach ($line in ($ChecksumText -split "`r?`n")) {
            $parts = $line.Trim() -split '\s+'
            if ($parts.Count -ge 2 -and $parts[1].TrimStart('*') -eq $FileName) {
                if ($parts[0] -notmatch '^[0-9a-fA-F]{64}$') {
                    throw "The checksum entry for $FileName is malformed. Nothing was installed."
                }
                return $parts[0].ToLowerInvariant()
            }
        }
        throw "The checksum list has no entry for $FileName. Nothing was installed."
    }

    function Test-PulseHash([string]$Path, [string]$Expected) {
        $actual = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
        return ($actual -eq $Expected.ToLowerInvariant())
    }

    function Save-PulseDownload([string]$Url, [string]$OutFile) {
        if (-not $Url.StartsWith('https://', [StringComparison]::OrdinalIgnoreCase)) {
            throw "Refusing to download over a non-https address: $Url"
        }
        try {
            Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing
        } catch {
            throw "Download failed: $Url ($($_.Exception.Message))"
        }
    }

    function Test-PathListHas([string]$PathList, [string]$Dir) {
        $want = $Dir.TrimEnd('\')
        foreach ($p in ($PathList -split ';')) {
            if ($p -and ([Environment]::ExpandEnvironmentVariables($p).TrimEnd('\') -ieq $want)) { return $true }
        }
        return $false
    }

    function Add-PulseToUserPath([string]$Dir) {
        # Read and write the raw registry value so entries such as %USERPROFILE%\bin
        # stay unexpanded (SetEnvironmentVariable would flatten them).
        $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
        try {
            $current = [string]$key.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            if (Test-PathListHas $current $Dir) { return $false }
            $new = if ($current) { $current.TrimEnd(';') + ';' + $Dir } else { $Dir }
            $key.SetValue('Path', $new, [Microsoft.Win32.RegistryValueKind]::ExpandString)
        } finally {
            $key.Close()
        }
        # Setting (then removing) a user variable this way tells Windows that the
        # environment changed, so new terminals see the new Path.
        [Environment]::SetEnvironmentVariable('ZEROKEV_PULSE_INSTALL', '1', 'User')
        [Environment]::SetEnvironmentVariable('ZEROKEV_PULSE_INSTALL', $null, 'User')
        return $true
    }

    function Install-Pulse {
        if ($PSVersionTable.PSVersion.Major -ge 6 -and -not $IsWindows) {
            throw "This installer is for Windows. On macOS or Linux run: curl -fsSL https://zerokev.com/pulse/install.sh | sh"
        }
        if ($PSVersionTable.PSVersion.Major -lt 6) {
            # Windows PowerShell 5.1 may default to TLS 1.0/1.1.
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        }

        $arch = Get-PulseArch
        $target = "windows-$arch"
        $fileName = "pulse-$target.exe"

        if ($env:PULSE_INSTALL_DIR) {
            $installDir = $env:PULSE_INSTALL_DIR
        } else {
            if (-not $env:LOCALAPPDATA) { throw 'LOCALAPPDATA is not set. Set PULSE_INSTALL_DIR to a folder you can write to.' }
            $installDir = Join-Path $env:LOCALAPPDATA 'Programs\ZeroKEV\Pulse'
        }
        $installDir = [IO.Path]::GetFullPath($installDir)
        $dest = Join-Path $installDir 'pulse.exe'

        Write-PulseLine 'ZeroKEV Pulse installer' 'White'
        Write-PulseLine "Platform: $target" 'DarkGray'

        $tmp = Join-Path ([IO.Path]::GetTempPath()) ('pulse-install-' + [Guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $tmp -Force | Out-Null
        try {
            Write-PulseLine 'Downloading checksum list' 'DarkGray'
            $sumsFile = Join-Path $tmp 'checksums'
            Save-PulseDownload "$PulseBase/checksums" $sumsFile
            $expected = Get-PulseExpectedHash ([IO.File]::ReadAllText($sumsFile)) $fileName

            Write-PulseLine "Downloading $fileName" 'DarkGray'
            $exe = Join-Path $tmp 'pulse.exe'
            Save-PulseDownload "$PulseBase/$target" $exe
            if ((Get-Item -LiteralPath $exe).Length -eq 0) { throw 'The download was empty. Nothing was installed.' }

            Write-PulseLine 'Verifying SHA-256' 'DarkGray'
            if (-not (Test-PulseHash $exe $expected)) {
                $actual = (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash.ToLowerInvariant()
                throw "Checksum mismatch for $fileName. Nothing was installed.`n  expected $expected`n  got      $actual`nTry again in a few minutes; if it keeps happening, download it from $PulsePage"
            }

            New-Item -ItemType Directory -Path $installDir -Force | Out-Null
            $staged = Join-Path $installDir 'pulse.exe.new'
            Copy-Item -LiteralPath $exe -Destination $staged -Force
            try {
                Move-Item -LiteralPath $staged -Destination $dest -Force
            } catch {
                Remove-Item -LiteralPath $staged -Force -ErrorAction SilentlyContinue
                throw "Cannot replace $dest. If Pulse is running, close it and try again. ($($_.Exception.Message))"
            }
            # A download by Invoke-WebRequest is normally not marked as from the
            # internet; clear the mark anyway if it is there. Not fatal if this fails.
            try { Unblock-File -LiteralPath $dest -ErrorAction SilentlyContinue } catch { $null = $_ }
        } finally {
            Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
        }

        try {
            $versionOut = & $dest version
        } catch {
            throw "Pulse was installed at $dest but did not run: $($_.Exception.Message)"
        }
        if ($LASTEXITCODE -ne 0) { throw "Pulse was installed at $dest but did not run (exit code $LASTEXITCODE)." }
        $versionLine = ($versionOut | Out-String).Trim()

        $addedToUserPath = Add-PulseToUserPath $installDir
        if (-not (Test-PathListHas $env:Path $installDir)) {
            $env:Path = $env:Path.TrimEnd(';') + ';' + $installDir
        }

        Write-Host ''
        Write-PulseLine "Installed $versionLine" 'Green'
        Write-Host "  at $dest"
        if ($addedToUserPath) {
            Write-Host "  added $installDir to your user Path (new terminals pick it up; this one already has it)"
        }

        $runName = 'pulse'
        $found = Get-Command pulse -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found -and ($found.Source -ne $dest)) {
            Write-Host ''
            Write-Host "Note: another pulse at $($found.Source) comes first on your Path."
            Write-Host "  Remove it, or run `"$dest`" directly."
            $runName = "& `"$dest`""
        }

        Write-Host ''
        Write-Host "Next: get a free token at $PulsePage and run:"
        Write-Host "  $runName login <token>"
        Write-Host 'Then try:'
        Write-Host "  $runName scan ."
        Write-Host "  $runName triage report.json"
    }

    Install-Pulse
}
