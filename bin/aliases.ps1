# Optional PowerShell versions of lv / chad / nvchad.
# You don't need these if bin\ is on PATH, because the .cmd files already work in PowerShell.
#
# Use them from plain PowerShell ($PROFILE) or Cmder's PowerShell tab (%CMDER_ROOT%\config\user_profile.ps1)
# by adding this line to that file:
#   . "$env:LOCALAPPDATA\nvim-configs\bin\aliases.ps1"

function lv   { Remove-Item env:NVIM_APPNAME -ErrorAction SilentlyContinue; nvim @args }
function chad { $env:NVIM_APPNAME = 'nvim-chad'; try { nvim @args } finally { Remove-Item env:NVIM_APPNAME } }
Set-Alias nvchad chad
