# pawline installer / updater (Windows)
# https://github.com/Bonny07/pawline
#
# One-liner (fresh install or update, PowerShell 5.1+):
#   iwr -useb https://raw.githubusercontent.com/Bonny07/pawline/master/install.ps1 | iex
#
# Or from a cloned repo:
#   powershell -ExecutionPolicy Bypass -File .\install.ps1

& {
  $repoRaw   = 'https://raw.githubusercontent.com/Bonny07/pawline/master'
  $claudeDir = Join-Path $env:USERPROFILE '.claude'
  $target    = Join-Path $claudeDir 'statusline.ps1'

  if (-not (Test-Path $claudeDir)) { New-Item -ItemType Directory -Path $claudeDir | Out-Null }

  # Prefer the local copy when running from a clone; otherwise download latest.
  $localSource = $null
  if ($PSScriptRoot) {
    $candidate = Join-Path $PSScriptRoot 'statusline.ps1'
    if (Test-Path $candidate) { $localSource = $candidate }
  }
  if ($localSource) {
    Copy-Item $localSource $target -Force -ErrorAction Stop
    Write-Output "Installed statusline.ps1 from local clone -> $target"
  } else {
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
    Invoke-WebRequest -UseBasicParsing -Uri "$repoRaw/statusline.ps1" -OutFile $target -ErrorAction Stop
    Write-Output "Downloaded latest statusline.ps1 -> $target"
  }

  # Wire up settings.json only when statusLine is not configured yet.
  $settingsPath = Join-Path $claudeDir 'settings.json'
  $cmd = "powershell -ExecutionPolicy Bypass -NoProfile -File `"$target`""
  if (Test-Path $settingsPath) {
    $settings = $null
    try { $settings = (Get-Content $settingsPath -Raw) | ConvertFrom-Json } catch {}
    if ($null -eq $settings) {
      Write-Output 'WARNING: could not parse settings.json - add this entry yourself:'
      Write-Output ('  "statusLine": { "type": "command", "command": "' + ($cmd -replace '"', '\"') + '" }')
    } elseif ($settings.PSObject.Properties['statusLine']) {
      Write-Output 'settings.json already has a statusLine entry - left untouched.'
    } else {
      $settings | Add-Member -NotePropertyName 'statusLine' -NotePropertyValue ([pscustomobject]@{ type = 'command'; command = $cmd })
      [IO.File]::WriteAllText($settingsPath, ($settings | ConvertTo-Json -Depth 100))
      Write-Output 'Added statusLine to settings.json.'
    }
  } else {
    $fresh = [pscustomobject]@{ statusLine = [pscustomobject]@{ type = 'command'; command = $cmd } }
    [IO.File]::WriteAllText($settingsPath, ($fresh | ConvertTo-Json -Depth 100))
    Write-Output 'Created settings.json with statusLine.'
  }

  Write-Output 'Done. The status line appears on your next interaction with Claude Code.'
}
