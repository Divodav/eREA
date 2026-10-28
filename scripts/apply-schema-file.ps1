param([Parameter(Mandatory=$true)][string]$File)
$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
if((Get-Content -LiteralPath 'supabase/.temp/project-ref' -Raw).Trim() -ne 'uxqrnhyvynjsrggkaldl'){throw 'DEV only.'}
& supabase db query --linked --dns-resolver https --file $File --output json
if($LASTEXITCODE -ne 0){throw 'SQL execution failed.'}
