-- 022: profile photos (FR-053, FR-049, T197). One small JPEG per user at <user_id>/avatar.jpg in a
-- private bucket. The owner can write and remove it; accepted friends can read it; there is no
-- public URL. delete-account removes the file and export-data includes it.

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('avatars', 'avatars', false, 524288, ARRAY['image/jpeg'])
ON CONFLICT (id) DO NOTHING;

CREATE POLICY avatars_own ON storage.objects FOR ALL TO authenticated
  USING (bucket_id = 'avatars' AND name = (SELECT auth.uid())::text || '/avatar.jpg')
  WITH CHECK (bucket_id = 'avatars' AND name = (SELECT auth.uid())::text || '/avatar.jpg');

-- CASE, because the order of AND is not guaranteed and names in other buckets are not uuids.
CREATE POLICY avatars_friends_read ON storage.objects FOR SELECT TO authenticated
  USING (CASE WHEN bucket_id = 'avatars' AND name ~ '^[0-9a-f-]{36}/avatar\.jpg$'
              THEN public.are_friends(split_part(name, '/', 1)::uuid, (SELECT auth.uid()))
              ELSE false END);
