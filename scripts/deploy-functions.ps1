$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
if((Get-Content -LiteralPath 'supabase/.temp/project-ref' -Raw).Trim() -ne 'uxqrnhyvynjsrggkaldl'){throw 'DEV only.'}
& supabase functions deploy --project-ref uxqrnhyvynjsrggkaldl --use-api --no-verify-jwt --prune --dns-resolver https --yes
if($LASTEXITCODE -ne 0){throw 'Edge deployment failed.'}
