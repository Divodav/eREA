$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
Set-Location $taskRoot
$taskRef = (Get-Content -LiteralPath 'supabase/.temp/project-ref' -Raw).Trim()
if ($taskRef -ne 'uxqrnhyvynjsrggkaldl') { throw 'This backup is restricted to eREA DEV.' }
$taskBackup = (Get-Content -LiteralPath '.rebuild-backup/LATEST' -Raw).Trim()
$taskSql = @'
create temporary table erea_backup_rows (schema_name text, table_name text, records jsonb);
do $backup$
declare t record;
begin
 for t in select schemaname,tablename from pg_tables
   where schemaname in ('public','app_private','auth','storage','supabase_migrations')
   and tablename <> 'spatial_ref_sys'
 loop
   execute format('insert into erea_backup_rows select %L,%L,coalesce(jsonb_agg(to_jsonb(t)),''[]''::jsonb) from %I.%I t',t.schemaname,t.tablename,t.schemaname,t.tablename);
 end loop;
end $backup$;
select jsonb_build_object(
 'project_ref','uxqrnhyvynjsrggkaldl','captured_at',now(),
 'tables',(select jsonb_agg(to_jsonb(t)) from erea_backup_rows t),
 'functions',(select jsonb_agg(jsonb_build_object('schema',n.nspname,'definition',pg_get_functiondef(p.oid))) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname in ('public','app_private') and p.prokind='f' and not exists(select 1 from pg_depend d where d.objid=p.oid and d.deptype='e')),
 'columns',(select jsonb_agg(to_jsonb(c)) from information_schema.columns c where table_schema in ('public','app_private')),
 'policies',(select jsonb_agg(to_jsonb(p)) from pg_policies p where schemaname in ('public','app_private','storage')),
 'constraints',(select jsonb_agg(jsonb_build_object('table',conrelid::regclass::text,'name',conname,'definition',pg_get_constraintdef(oid))) from pg_constraint where connamespace in ('public'::regnamespace,'app_private'::regnamespace)),
 'triggers',(select jsonb_agg(jsonb_build_object('definition',pg_get_triggerdef(oid))) from pg_trigger where not tgisinternal)
) as backup;
'@
$taskSqlFile = Join-Path $taskBackup 'snapshot.sql'
[IO.File]::WriteAllText($taskSqlFile,$taskSql)
$taskResult = & supabase db query --linked --file $taskSqlFile --output json
if ($LASTEXITCODE -ne 0) { throw 'DEV database backup failed.' }
$taskParsed = ($taskResult -join "`n") | ConvertFrom-Json
if (-not $taskParsed.rows[0].backup.tables) { throw 'Empty backup: abort.' }
[IO.File]::WriteAllText((Join-Path $taskBackup 'database.json'),($taskResult -join "`n"))
Write-Output ('DEV database snapshot saved: ' + $taskParsed.rows[0].backup.tables.Count + ' tables, private local backup.')
