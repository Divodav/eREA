$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
if ((Get-Content 'supabase/.temp/project-ref' -Raw).Trim() -ne 'utwfnobtrmwrdhfglpis') { throw 'DEV only.' }
New-Item -ItemType Directory -Path '.local' -Force | Out-Null
$taskKeys=(& supabase projects api-keys --project-ref utwfnobtrmwrdhfglpis --dns-resolver https --output json | Out-String) | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) { throw 'Key retrieval failed.' }
$taskPublic=($taskKeys | Where-Object name -eq 'anon').api_key
$taskService=($taskKeys | Where-Object name -eq 'service_role').api_key
if (-not $taskPublic -or -not $taskService) { throw 'Missing API keys.' }
$taskConfig=@{SUPABASE_URL='https://utwfnobtrmwrdhfglpis.supabase.co';SUPABASE_PUBLISHABLE_KEY=$taskPublic;GOOGLE_MAPS_ENABLED='false';APP_ENV='development'}
[IO.File]::WriteAllText((Join-Path (Get-Location) '.local/dev-public.json'),($taskConfig | ConvertTo-Json))
[IO.File]::WriteAllText((Join-Path (Get-Location) '.local/dev-server.json'),(@{url=$taskConfig.SUPABASE_URL;service=$taskService} | ConvertTo-Json))
$taskAdmin="VITE_APP_ENV=development`nVITE_SUPABASE_URL=$($taskConfig.SUPABASE_URL)`nVITE_SUPABASE_ANON_KEY=$taskPublic`n"
[IO.File]::WriteAllText((Join-Path (Get-Location) 'apps/erea_admin/.env.local'),$taskAdmin)
Write-Output 'DEV public build configuration created; server credentials stay in ignored .local/.'
