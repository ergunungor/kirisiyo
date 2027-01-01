-- ESKİ (Sidney) projede çalıştırın: Supabase > SQL Editor.
-- Yalnızca okur, hiçbir şeyi değiştirmez. Veri satırlarını değil, yapıyı döker.
-- Sonucu "Export > Download CSV" ile indirin.
with t as (
    select c.oid, c.relname, c.relkind, c.relrowsecurity, c.relforcerowsecurity, c.reloptions
    from pg_class c
    where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v', 'm', 'S')
)
select 'tablo' as tur, relname::text as ad,
       format('kind=%s rls=%s force=%s options=%s', relkind, relrowsecurity, relforcerowsecurity, reloptions) as tanim
from t
union all
select 'sutun', t.relname || '.' || lpad(a.attnum::text, 2, '0') || '.' || a.attname,
       format_type(a.atttypid, a.atttypmod)
       || case when a.attnotnull then ' not null' else '' end
       || coalesce(' default ' || pg_get_expr(d.adbin, d.adrelid), '')
       || case when a.attidentity <> '' then ' identity=' || a.attidentity::text else '' end
       || case when a.attgenerated <> '' then ' generated' else '' end
from t
join pg_attribute a on a.attrelid = t.oid and a.attnum > 0 and not a.attisdropped
left join pg_attrdef d on d.adrelid = t.oid and d.adnum = a.attnum
where t.relkind = 'r'
union all
select 'kisit', t.relname || '.' || c.conname, pg_get_constraintdef(c.oid)
from t join pg_constraint c on c.conrelid = t.oid
union all
select 'indeks', indexname::text, indexdef from pg_indexes where schemaname = 'public'
union all
select 'gorunum', relname::text, pg_get_viewdef(oid, true) from t where relkind in ('v', 'm')
union all
select 'fonksiyon', p.oid::regprocedure::text, pg_get_functiondef(p.oid)
from pg_proc p
where p.pronamespace = 'public'::regnamespace and p.prokind = 'f'
  and not exists (select 1 from pg_depend x where x.objid = p.oid and x.deptype = 'e')
union all
select 'fonksiyon_yetki', p.oid::regprocedure::text,
       format('anon=%s authenticated=%s',
              has_function_privilege('anon', p.oid, 'execute'),
              has_function_privilege('authenticated', p.oid, 'execute'))
from pg_proc p
where p.pronamespace = 'public'::regnamespace and p.prokind = 'f'
  and not exists (select 1 from pg_depend x where x.objid = p.oid and x.deptype = 'e')
union all
select 'tablo_yetki', table_name || '.' || grantee,
       string_agg(privilege_type, ',' order by privilege_type)
from information_schema.role_table_grants
where table_schema = 'public' and grantee in ('anon', 'authenticated')
group by table_name, grantee
union all
select 'sutun_yetki', table_name || '.' || column_name || '.' || grantee,
       string_agg(privilege_type, ',' order by privilege_type)
from information_schema.column_privileges g
where table_schema = 'public' and grantee in ('anon', 'authenticated')
  and not exists (
      select 1 from information_schema.role_table_grants r
      where r.table_schema = 'public' and r.table_name = g.table_name
        and r.grantee = g.grantee and r.privilege_type = g.privilege_type)
group by table_name, column_name, grantee
union all
select 'politika', schemaname || '.' || tablename || '.' || policyname,
       format('%s for %s to %s using (%s) check (%s)', permissive, cmd, roles::text, qual, with_check)
from pg_policies where schemaname in ('public', 'storage')
union all
select 'tetikleyici', g.tgname::text, pg_get_triggerdef(g.oid)
from pg_trigger g
join pg_class c on c.oid = g.tgrelid
join pg_proc p on p.oid = g.tgfoid
where not g.tgisinternal
  and (c.relnamespace = 'public'::regnamespace or p.pronamespace = 'public'::regnamespace)
union all
select 'tip', ty.typname::text, string_agg(e.enumlabel, ',' order by e.enumsortorder)
from pg_type ty join pg_enum e on e.enumtypid = ty.oid
where ty.typnamespace = 'public'::regnamespace
group by ty.typname
union all
select 'yayin', pubname || '.' || tablename, schemaname::text from pg_publication_tables
where schemaname = 'public'
union all
select 'eklenti', extname::text, extversion from pg_extension
union all
select 'depo', id, format('public=%s', public) from storage.buckets
order by 1, 2;
