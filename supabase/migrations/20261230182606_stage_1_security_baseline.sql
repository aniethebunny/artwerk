-- ArtWerk Stage 1: Security baseline
-- This migration was applied to the hosted project on 2026-12-31.
-- Keep this file in version control so future environments receive the
-- same security configuration.

CREATE OR REPLACE FUNCTION public.rls_auto_enable()
RETURNS event_trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $function$
DECLARE
  cmd record;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_catalog.pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND schema_name = 'public'
      AND object_type IN ('table', 'partitioned table')
      AND objid <> 0
  LOOP
    EXECUTE pg_catalog.format(
      'ALTER TABLE %s ENABLE ROW LEVEL SECURITY',
      cmd.objid::pg_catalog.regclass
    );

    RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.objid::pg_catalog.regclass;
  END LOOP;
END;
$function$;

REVOKE ALL ON FUNCTION public.rls_auto_enable()
  FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.rls_auto_enable()
  TO postgres;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE ALL ON TABLES FROM anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE ALL ON SEQUENCES FROM anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE ALL ON FUNCTIONS FROM anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres
  REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
