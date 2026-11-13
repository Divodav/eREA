$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$taskRef=(Get-Content -LiteralPath 'supabase/.temp/project-ref' -Raw).Trim()
if($taskRef -ne 'uxqrnhyvynjsrggkaldl'){throw 'DEV only.'}
$taskProjects=(& supabase projects list --dns-resolver https --output json | Out-String) | ConvertFrom-Json
if($LASTEXITCODE -ne 0 -or -not ($taskProjects | Where-Object { $_.id -eq $taskRef -and $_.name -eq 'eREA - Dev' -and $_.linked })){throw 'DEV identity verification failed.'}
$taskSource=Get-Content -LiteralPath 'supabase/schema/35_pro_history.sql' -Raw -Encoding UTF8
$taskSql="begin;`n"+$taskSource+"`nrevoke all on function public.pro_transaction_history(text,text,integer,integer) from public,anon,authenticated;`ngrant execute on function public.pro_transaction_history(text,text,integer,integer) to authenticated,service_role;`nnotify pgrst,'reload schema';`ncommit;"
[IO.File]::WriteAllText((Join-Path (Get-Location).Path '.local/pro-history-deploy.sql'),$taskSql,[Text.UTF8Encoding]::new($false))
& supabase db query --linked --dns-resolver https --file '.local/pro-history-deploy.sql' --output json
if($LASTEXITCODE -ne 0){throw 'DEV function deployment failed.'}
