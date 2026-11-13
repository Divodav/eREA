param([switch]$Apply,[switch]$Verify)
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
Set-Location $taskRoot
$taskRef = (Get-Content -LiteralPath 'supabase/.temp/project-ref' -Raw).Trim()
if ($taskRef -ne 'uxqrnhyvynjsrggkaldl') { throw 'Rebuild restricted to eREA DEV.' }
$taskProjects = (& supabase projects list --dns-resolver https --output json | Out-String) | ConvertFrom-Json
if ($LASTEXITCODE -ne 0 -or -not ($taskProjects | Where-Object { $_.id -eq $taskRef -and $_.name -eq 'eREA - Dev' -and $_.linked })) { throw 'DEV identity verification failed.' }
$taskBackup = (Get-Content -LiteralPath '.rebuild-backup/LATEST' -Raw).Trim()
if (-not (Test-Path -LiteralPath (Join-Path $taskBackup 'database.json'))) { throw 'Database backup is required.' }
New-Item -ItemType Directory -Path '.local' -Force | Out-Null
$taskPrefix = @'
begin;
set local lock_timeout='5s';
drop schema if exists app_private cascade;
drop schema public cascade;
create schema public;
grant usage on schema public to postgres,anon,authenticated,service_role;
do $$ declare p record; begin
 for p in select policyname from pg_policies where schemaname='storage' and tablename='objects' loop
  execute format('drop policy %I on storage.objects',p.policyname);
 end loop;
end $$;
'@
$taskSchema = (Get-ChildItem -LiteralPath 'supabase/schema' -Filter '*.sql' | Sort-Object Name | ForEach-Object { Get-Content -LiteralPath $_.FullName -Raw -Encoding UTF8 }) -join "`n"
if ($Verify) { $taskSchema += "`n"+(Get-Content -LiteralPath 'supabase/tests/rebuild_contract.sql' -Raw -Encoding UTF8) }
$taskSuffix = if ($Apply) { "`ndelete from auth.users;`ndrop schema if exists supabase_migrations cascade;`ncommit;`nselect 'DEV rebuilt' as result;" } else { "`nrollback;`nselect 'Schema validated; original database restored by rollback' as result;" }
$taskFile = Join-Path $taskRoot '.local/rebuild.sql'
[IO.File]::WriteAllText($taskFile,$taskPrefix+"`n"+$taskSchema+$taskSuffix,[Text.UTF8Encoding]::new($false))
& supabase db query --linked --dns-resolver https --file $taskFile --output json
if ($LASTEXITCODE -ne 0) { throw 'Schema validation/deployment failed; transaction rolled back.' }
