-- Dashboard call counts, recalls included: each lead counts once per rep per
-- day (Eastern), matching dailyCalls() in lib/first-calls.ts.
-- SECURITY INVOKER: RLS scopes it like get_dashboard_first_calls, which it
-- replaces on the dashboard.
CREATE OR REPLACE FUNCTION public.get_dashboard_daily_calls(
  p_workspace_id uuid,
  p_user_id      uuid,
  p_since        timestamptz,
  p_today        timestamptz
) RETURNS TABLE(calls bigint, calls_today bigint)
LANGUAGE sql STABLE SECURITY INVOKER
SET search_path TO 'public'
AS $$
  SELECT
    (SELECT count(*) FROM (
       SELECT DISTINCT logged_by, lead_id, (called_at AT TIME ZONE 'America/New_York')::date
       FROM   call_logs
       WHERE  workspace_id = p_workspace_id AND lead_id IS NOT NULL AND called_at >= p_since) d),
    (SELECT count(DISTINCT lead_id) FROM call_logs
     WHERE  workspace_id = p_workspace_id AND logged_by = p_user_id AND called_at >= p_today);
$$;
REVOKE EXECUTE ON FUNCTION public.get_dashboard_daily_calls(uuid, uuid, timestamptz, timestamptz) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_dashboard_daily_calls(uuid, uuid, timestamptz, timestamptz)
  TO authenticated, service_role;
