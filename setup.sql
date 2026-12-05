-- みんなのアルバム（minna-album）の保存先。sizucu compass の Supabase に相乗り（2026-12-05）
-- 箱は公開（URL を知っていれば見られる）。一覧は「鍵」を知っている人だけが関数で取れる。
-- 匿名で書けるのは「20字以上の鍵/」で始まる場所だけ。1ファイル50MBまで（無料枠の上限）。
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('minna-album', 'minna-album', true, 52428800, array['image/*','video/*'])
on conflict (id) do update set public = true, file_size_limit = 52428800, allowed_mime_types = array['image/*','video/*'];

drop policy if exists "minna_album_insert" on storage.objects;
create policy "minna_album_insert" on storage.objects for insert to anon, authenticated
with check (bucket_id = 'minna-album' and length(split_part(name, '/', 1)) >= 20);

create or replace function public.minna_album_list(p_key text)
returns table(name text, created_at timestamptz, size bigint, mimetype text)
language sql security definer set search_path = '' as $$
  select o.name, o.created_at, (o.metadata->>'size')::bigint, o.metadata->>'mimetype'
  from storage.objects o
  where o.bucket_id = 'minna-album'
    and length(p_key) >= 20 and p_key ~ '^[A-Za-z0-9_-]+$'
    and o.name like p_key || '/%'
  order by o.created_at desc
  limit 3000
$$;
revoke all on function public.minna_album_list(text) from public;
grant execute on function public.minna_album_list(text) to anon, authenticated;
