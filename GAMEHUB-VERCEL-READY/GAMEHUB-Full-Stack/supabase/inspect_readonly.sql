-- GAMEHUB Supabase audit queries.
-- Every executable statement below is a SELECT. Run one statement at a time.
-- These queries inspect metadata only; they do not read user rows or credentials.
-- Supabase Auth providers and redirect URLs are dashboard settings, not SQL catalog data.

-- 1. Required tables and views: presence and actual object type.
select expected.object_name,
       expected.expected_type,
       coalesce(t.table_type, 'MISSING') as actual_type,
       (t.table_name is not null and t.table_type = expected.expected_type) as expected_type_matches
from (
  select 'profiles'::text as object_name, 'BASE TABLE'::text as expected_type
  union all select 'games', 'BASE TABLE'
  union all select 'favorites', 'BASE TABLE'
  union all select 'reviews', 'BASE TABLE'
  union all select 'downloads', 'BASE TABLE'
  union all select 'settings', 'BASE TABLE'
  union all select 'activity', 'BASE TABLE'
  union all select 'game_download_counts', 'VIEW'
  union all select 'approved_reviews', 'VIEW'
) as expected
left join information_schema.tables t
  on t.table_schema = 'public'
  and t.table_name = expected.object_name
order by expected.expected_type, expected.object_name;

-- 2. Column types for GAMEHUB tables and views.
select table_name,
       column_name,
       data_type,
       udt_name,
       is_nullable,
       ordinal_position
from information_schema.columns
where table_schema = 'public'
  and table_name in (
    'profiles', 'games', 'favorites', 'reviews', 'downloads',
    'settings', 'activity', 'game_download_counts', 'approved_reviews'
  )
order by table_name, ordinal_position;

-- 3. Foreign keys, referenced columns, and delete/update behavior.
select tc.table_name,
       kcu.column_name,
       ccu.table_name as referenced_table,
       ccu.column_name as referenced_column,
       rc.update_rule,
       rc.delete_rule,
       tc.constraint_name
from information_schema.table_constraints tc
join information_schema.key_column_usage kcu
  on kcu.constraint_schema = tc.constraint_schema
  and kcu.constraint_name = tc.constraint_name
  and kcu.table_name = tc.table_name
join information_schema.constraint_column_usage ccu
  on ccu.constraint_schema = tc.constraint_schema
  and ccu.constraint_name = tc.constraint_name
join information_schema.referential_constraints rc
  on rc.constraint_schema = tc.constraint_schema
  and rc.constraint_name = tc.constraint_name
where tc.constraint_schema = 'public'
  and tc.constraint_type = 'FOREIGN KEY'
  and tc.table_name in ('profiles', 'games', 'favorites', 'reviews', 'downloads')
order by tc.table_name, tc.constraint_name, kcu.ordinal_position;

-- 4. Row-level security enabled/forced state on application and Storage tables.
select n.nspname as schema_name,
       c.relname as table_name,
       c.relrowsecurity as rls_enabled,
       c.relforcerowsecurity as rls_forced
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname in ('public', 'storage')
  and c.relkind in ('r', 'p')
  and (
    (n.nspname = 'public' and c.relname in (
      'profiles', 'games', 'favorites', 'reviews', 'downloads', 'settings', 'activity'
    ))
    or (n.nspname = 'storage' and c.relname in ('buckets', 'objects'))
  )
order by n.nspname, c.relname;

-- 5. RLS policies, roles, commands, row predicates, and write checks.
select schemaname,
       tablename,
       policyname,
       permissive,
       roles,
       cmd,
       qual as using_expression,
       with_check
from pg_policies
where schemaname in ('public', 'storage')
order by schemaname, tablename, policyname;

-- 6. is_active_admin function metadata, execution grants, and non-sensitive logic indicators.
select n.nspname as schema_name,
       p.proname as function_name,
       pg_get_function_identity_arguments(p.oid) as arguments,
       pg_get_function_result(p.oid) as return_type,
       p.prosecdef as security_definer,
       p.proconfig as function_settings,
       has_function_privilege('anon', p.oid, 'EXECUTE') as executable_by_anon,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') as executable_by_authenticated,
       position('auth.uid' in lower(p.prosrc)) > 0 as checks_auth_uid,
       position('profiles' in lower(p.prosrc)) > 0 as reads_profiles,
       position('role' in lower(p.prosrc)) > 0 as mentions_role,
       position('status' in lower(p.prosrc)) > 0 as mentions_status
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname = 'is_active_admin'
order by arguments;

-- 7. SECURITY DEFINER function metadata and execution grants.
-- Source text is intentionally not returned, to avoid exposing hard-coded credentials.
select n.nspname as schema_name,
       p.proname as function_name,
       pg_get_function_identity_arguments(p.oid) as arguments,
       pg_get_function_result(p.oid) as return_type,
       p.proconfig as function_settings,
       has_function_privilege('anon', p.oid, 'EXECUTE') as executable_by_anon,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') as executable_by_authenticated,
       has_function_privilege('service_role', p.oid, 'EXECUTE') as executable_by_service_role,
       position('search_path=' in array_to_string(coalesce(p.proconfig, array[]::text[]), ',')) > 0
         as has_search_path_setting
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname in ('public', 'storage')
  and p.prosecdef
order by n.nspname, p.proname, arguments;

-- 8. Table-level grants for application and Storage tables.
select grantee,
       table_schema,
       table_name,
       privilege_type,
       is_grantable
from information_schema.table_privileges
where table_schema in ('public', 'storage')
  and grantee in ('anon', 'authenticated', 'service_role', 'PUBLIC', 'public')
order by table_schema, table_name, grantee, privilege_type;

-- 9. Column-level grants, useful for checking sensitive profile fields.
select grantee,
       table_schema,
       table_name,
       column_name,
       privilege_type,
       is_grantable
from information_schema.column_privileges
where table_schema = 'public'
  and table_name in ('profiles', 'games', 'reviews', 'downloads')
  and grantee in ('anon', 'authenticated', 'service_role', 'PUBLIC', 'public')
order by table_name, column_name, grantee, privilege_type;

-- 10. Function/RPC grants.
select grantee,
       routine_schema,
       routine_name,
       specific_name,
       privilege_type,
       is_grantable
from information_schema.routine_privileges
where routine_schema in ('public', 'storage')
  and grantee in ('anon', 'authenticated', 'service_role', 'PUBLIC', 'public')
order by routine_schema, routine_name, grantee, privilege_type;

-- 11. Storage bucket configuration only; no file names or file contents are selected.
select id,
       name,
       public,
       file_size_limit,
       allowed_mime_types,
       created_at,
       updated_at
from storage.buckets
order by id;

-- 12. Existing function-name conflicts checked by bootstrap_gamehub_final.sql.
select n.nspname as schema_name,
       p.proname as function_name,
       pg_get_function_identity_arguments(p.oid) as arguments,
       p.prokind as object_kind,
       p.prosecdef as security_definer,
       p.proconfig as function_settings,
       has_function_privilege('anon', p.oid, 'EXECUTE') as executable_by_anon,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') as executable_by_authenticated,
       has_function_privilege('service_role', p.oid, 'EXECUTE') as executable_by_service_role
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname in (
    'is_active_admin',
    'create_profile_for_new_user',
    'admin_update_profile',
    'admin_delete_user',
    'bootstrap_first_admin',
    'record_download',
    'set_review_name',
    'reset_review_moderation'
  )
order by n.nspname, p.proname, arguments;

-- 13. Existing trigger-name and trigger-function conflicts checked by the bootstrap.
select trigger_schema,
       event_object_schema,
       event_object_table,
       trigger_name,
       action_timing,
       event_manipulation,
       action_orientation,
       action_statement
from information_schema.triggers
where (event_object_schema = 'auth'
       and event_object_table = 'users'
       and trigger_name = 'on_auth_user_created')
   or (event_object_schema = 'public'
       and event_object_table = 'reviews'
       and trigger_name in ('before_review_save', 'before_review_edit'))
   or action_statement ilike any (array[
     '%create_profile_for_new_user%',
     '%set_review_name%',
     '%reset_review_moderation%'
   ])
order by event_object_schema, event_object_table, trigger_name;
