-- bajetAI Database Schema
-- Migration: 016_storage_bucket_and_realtime
-- Description: Codify setup that was previously done by hand in the hosted
--              Supabase dashboard: the public `documents` storage bucket, its
--              policies (see 002_rls_policies.sql section 6), and Realtime on
--              the documents table (used by the dashboard documents page).
-- Date: 2026-11-24

-- ============================================================================
-- 1. STORAGE BUCKET
-- ============================================================================
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('documents', 'documents', true, 52428800, ARRAY['application/pdf'])
ON CONFLICT (id) DO NOTHING;

-- Private bucket for extracted document text (written/read by server code
-- with the service role only, so it needs no policies).
INSERT INTO storage.buckets (id, name, public)
VALUES ('extracted-text', 'extracted-text', false)
ON CONFLICT (id) DO NOTHING;

-- ============================================================================
-- 2. STORAGE POLICIES
-- ============================================================================
DROP POLICY IF EXISTS "Officials can upload files" ON storage.objects;
CREATE POLICY "Officials can upload files"
  ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'documents' AND public.is_official(auth.uid()));

DROP POLICY IF EXISTS "Anyone can download files" ON storage.objects;
CREATE POLICY "Anyone can download files"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'documents');

DROP POLICY IF EXISTS "Officials can delete files" ON storage.objects;
CREATE POLICY "Officials can delete files"
  ON storage.objects FOR DELETE TO authenticated
  USING (bucket_id = 'documents' AND public.is_official(auth.uid()));

-- ============================================================================
-- 3. REALTIME
-- ============================================================================
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'documents'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.documents;
  END IF;
END $$;
