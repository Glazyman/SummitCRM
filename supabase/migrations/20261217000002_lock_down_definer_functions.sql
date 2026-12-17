-- SECURITY DEFINER functions bypass RLS, and every one of these was callable
-- with the public anon key via /rest/v1/rpc. The app only calls them through
-- the service-role client, so close them to anon and authenticated.
-- Left as they were: the RLS helper functions (is_admin, has_role, ...), which
-- only answer for auth.uid(), and trigger functions (not callable over RPC).
DO $$
DECLARE
  fn text;
BEGIN
  FOREACH fn IN ARRAY ARRAY[
    'add_workspace_claims(jsonb)',
    'bulk_update_leads(uuid, uuid[], uuid, text, uuid, boolean, boolean)',
    'check_unsubscribed(uuid, text)',
    'cleanup_ai_cache()',
    'cleanup_old_notifications()',
    'get_batch_analytics(uuid, uuid[])',
    'get_call_stats_by_rep(uuid, timestamptz, timestamptz)',
    'get_email_metrics_analytics(uuid, timestamptz, timestamptz, uuid)',
    'get_leads_assigned_status_counts(uuid)',
    'get_leads_status_counts(uuid)',
    'get_leads_status_counts_for_rep(uuid, uuid)',
    'get_pipeline_leads_json(uuid, uuid, integer, text)',
    'get_pipeline_stage_overflow(uuid, uuid, uuid, integer, integer)',
    'get_reps_analytics(uuid, timestamptz, timestamptz)',
    'get_time_series_analytics(uuid, timestamptz, timestamptz, uuid, uuid)',
    'get_unique_leads_called_by_rep(uuid, timestamptz)',
    'get_unique_leads_called_by_rep_range(uuid, timestamptz, timestamptz)',
    'get_users_by_ids(uuid, uuid[])',
    'get_workspace_leads(uuid, uuid, integer)',
    'get_workspace_leads_json(uuid, uuid, integer)',
    'increment_campaign_bounced(uuid)',
    'increment_campaign_clicked(uuid)',
    'increment_campaign_opened(uuid)',
    'increment_campaign_replied(uuid)',
    'increment_campaign_sent(uuid)',
    'log_activity(uuid, uuid, public.activity_type, jsonb)',
    'recompute_lead_last_activity(uuid)',
    'release_send_lock()',
    'reset_all_quotas()',
    'seed_default_pipeline_stages(uuid)',
    'try_acquire_send_lock()',
    'try_increment_quota(uuid)'
  ] LOOP
    EXECUTE format('REVOKE EXECUTE ON FUNCTION public.%s FROM PUBLIC, anon, authenticated', fn);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO service_role', fn);
  END LOOP;
END $$;

-- JWT hook: Supabase Auth calls it as supabase_auth_admin.
GRANT EXECUTE ON FUNCTION public.add_workspace_claims(jsonb) TO supabase_auth_admin;

-- The dashboard calls this one with the logged-in user's client.
REVOKE EXECUTE ON FUNCTION public.get_unique_leads_called(uuid, uuid, timestamptz) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_unique_leads_called(uuid, uuid, timestamptz) TO authenticated, service_role;

-- sending_accounts_safe: not used by the app. It ran as its owner (no RLS)
-- and anon could select and even write through it.
REVOKE ALL ON public.sending_accounts_safe FROM anon, authenticated;
ALTER VIEW public.sending_accounts_safe SET (security_invoker = on);
