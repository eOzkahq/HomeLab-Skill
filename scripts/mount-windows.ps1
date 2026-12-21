<#
.SYNOPSIS
  Persistently maps ORG-SHARED as a clickable Z: drive on Windows over Tailscale.
.EXAMPLE
  .\mount-windows.ps1 -Username employee1
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$Username,

    [string]$Server = "100.64.0.10",
    [string]$Share = "ORG-SHARED",
    [string]$DriveLetter = "Z:"
)

$uncPath = "\\$Server\$Share"
$securePass = Read-Host -Prompt "Enter Samba password for $Username" -AsSecureString
$bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePass)
$plainPass = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)

try {
    Write-Host "Removing any stale connection on $DriveLetter..."
    net use $DriveLetter /delete /y 2>$null | Out-Null

    Write-Host "Saving credentials to Windows Credential Manager..."
    cmdkey /add:$Server /user:$Username /pass:$plainPass | Out-Null

    Write-Host "Mapping $DriveLetter -> $uncPath (persistent)..."
    net use $DriveLetter $uncPath /persistent:yes

    if ($LASTEXITCODE -eq 0) {
        Write-Host "Success! Open File Explorer -> This PC to access $DriveLetter" -ForegroundColor Green
    } else {
        Write-Error "Failed to map drive. Verify Tailscale is connected and Samba credentials are valid."
    }
}
finally {
    [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    $plainPass = $null
}
