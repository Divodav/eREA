$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$taskDevRef = 'uxqrnhyvynjsrggkaldl'
if ((Get-Content 'supabase/.temp/project-ref' -Raw).Trim() -ne $taskDevRef) { throw 'DEV only.' }
New-Item -ItemType Directory -Path '.local' -Force | Out-Null
$taskKeys=(& supabase projects api-keys --project-ref $taskDevRef --dns-resolver https --output json | Out-String) | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) { throw 'Key retrieval failed.' }
$taskPublic=($taskKeys | Where-Object type -eq 'publishable').api_key
$taskService=($taskKeys | Where-Object name -eq 'service_role').api_key
if (-not $taskPublic -or -not $taskService) { throw 'Missing API keys.' }
$taskConfigPath=Join-Path (Get-Location) '.local/dev-public.json'
$taskConfig=if(Test-Path -LiteralPath $taskConfigPath){Get-Content -LiteralPath $taskConfigPath -Raw | ConvertFrom-Json -AsHashtable}else{@{}}
$taskConfig['SUPABASE_URL']="https://$taskDevRef.supabase.co"
$taskConfig['SUPABASE_PUBLISHABLE_KEY']=$taskPublic
$taskConfig['GOOGLE_MAPS_ENABLED']='false'
$taskConfig['APP_ENV']='development'
if(-not $taskConfig.ContainsKey('GOOGLE_OAUTH_ENABLED')){$taskConfig['GOOGLE_OAUTH_ENABLED']=$false}
if(-not $taskConfig.ContainsKey('APPLE_OAUTH_ENABLED')){$taskConfig['APPLE_OAUTH_ENABLED']=$false}
if(-not $taskConfig.ContainsKey('APPLE_OAUTH_ANDROID_ENABLED')){$taskConfig['APPLE_OAUTH_ANDROID_ENABLED']=$false}
[IO.File]::WriteAllText($taskConfigPath,($taskConfig | ConvertTo-Json))
[IO.File]::WriteAllText((Join-Path (Get-Location) '.local/dev-server.json'),(@{url=$taskConfig.SUPABASE_URL;service=$taskService} | ConvertTo-Json))
$taskAdmin="VITE_APP_ENV=development`nVITE_SUPABASE_URL=$($taskConfig.SUPABASE_URL)`nVITE_SUPABASE_ANON_KEY=$taskPublic`n"
[IO.File]::WriteAllText((Join-Path (Get-Location) 'apps/erea_admin/.env.local'),$taskAdmin)
Write-Output 'eREA DEV configuration refreshed; existing OAuth settings preserved and server credentials stay in ignored .local/.'
