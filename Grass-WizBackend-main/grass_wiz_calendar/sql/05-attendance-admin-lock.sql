-- ============================================
-- ATTENDANCE: signed-in users may add or update any date
-- Run once in the Supabase SQL Editor. Safe to re-run.
--
-- Creates an admins table (just the admin emails), a gw_is_admin()
-- helper the app and the policies can call, and replaces the attendance
-- access rules:
--   - every signed-in user can READ attendance
--   - any signed-in user can add or change attendance for any date
--   - only admins can delete attendance records
-- ============================================

CREATE TABLE IF NOT EXISTS admins (
    email TEXT PRIMARY KEY
);
ALTER TABLE admins ENABLE ROW LEVEL SECURITY;
-- deliberately no policies: the table is only read through gw_is_admin()
-- below (SECURITY DEFINER), so even the list of admins is not visible in the app

-- The admin accounts. Add more rows for other admins.
INSERT INTO admins (email) VALUES ('thegrasswizz@gmail.com')
ON CONFLICT (email) DO NOTHING;

CREATE OR REPLACE FUNCTION public.gw_is_admin() RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM public.admins WHERE email = (auth.jwt() ->> 'email'));
$$;

DROP POLICY IF EXISTS "Authenticated access to attendance" ON attendance;
DROP POLICY IF EXISTS "Signed-in users read attendance" ON attendance;
DROP POLICY IF EXISTS "Recent attendance insert" ON attendance;
DROP POLICY IF EXISTS "Recent attendance update" ON attendance;
DROP POLICY IF EXISTS "Signed-in attendance insert" ON attendance;
DROP POLICY IF EXISTS "Signed-in attendance update" ON attendance;
DROP POLICY IF EXISTS "Admins delete attendance" ON attendance;

CREATE POLICY "Signed-in users read attendance" ON attendance
  FOR SELECT TO authenticated USING (true);

CREATE POLICY "Signed-in attendance insert" ON attendance
  FOR INSERT TO authenticated
  WITH CHECK (true);

CREATE POLICY "Signed-in attendance update" ON attendance
  FOR UPDATE TO authenticated
  USING (true)
  WITH CHECK (true);

CREATE POLICY "Admins delete attendance" ON attendance
  FOR DELETE TO authenticated USING (public.gw_is_admin());
