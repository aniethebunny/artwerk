-- Recovered from the exact SQL statement recorded in the hosted Supabase migration ledger.
-- Original migration: 20261230185704 artwerk_private_rpc_execution_grants
-- Do not edit this historical migration. Add a new migration for future changes.

GRANT EXECUTE ON FUNCTION private.admin_review_artist_application(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION private.admin_review_artwork(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION private.submit_artwork_for_review(uuid) TO authenticated;
