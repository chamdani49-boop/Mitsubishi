-- =====================================================================
-- Panel "Kuota Supabase" di dasbor admin website Dani · Mitsubishi
-- Cara pakai: Supabase → SQL Editor → New query → tempel SEMUA isi file ini → Run.
-- Jalankan SETELAH supabase-setup.sql dan supabase-statistik.sql. Aman dijalankan ulang.
--
-- Membuat satu fungsi baca-saja yang hanya bisa dipanggil admin. Isinya:
-- ukuran database, ukuran file di penyimpanan, dan jumlah kunjungan sejak awal
-- siklus tagihan (untuk memperkirakan tarikan data / egress).
-- Tidak mengubah atau menghapus data apa pun.
-- =====================================================================

create or replace function public.kuota(p_since timestamptz default date_trunc('month', now()))
returns json
language plpgsql stable security definer
set search_path = public, storage
as $$
begin
  if not public.is_admin() then
    raise exception 'Khusus admin';
  end if;
  return json_build_object(
    'db',    pg_database_size(current_database()),
    'ev_n',  (select count(*) from public.events),
    'ev_b',  pg_total_relation_size('public.events'),
    'ld_n',  (select count(*) from public.leads),
    'ld_b',  pg_total_relation_size('public.leads'),
    'cfg_b', (select coalesce(octet_length(data::text), 0) from public.site_config where id = 1),
    'st_n',  (select count(*) from storage.objects where bucket_id = 'media'),
    'st_b',  (select coalesce(sum((metadata->>'size')::bigint), 0) from storage.objects where bucket_id = 'media'),
    'files', (select coalesce(json_object_agg(name, coalesce((metadata->>'size')::bigint, 0)), '{}'::json)
                from storage.objects where bucket_id = 'media'),
    'ev_m',  (select count(*) from public.events where t >= p_since),
    'ns',    (select count(distinct sid) from public.events where t >= p_since and nw),
    'rs',    (select count(distinct sid) from public.events where t >= p_since and not nw),
    'car',   (select coalesce(json_object_agg(item, n), '{}'::json) from (
                select item, count(distinct sid) n from public.events
                where t >= p_since and ev = 'car' and nw and item is not null group by item) x),
    'pdf',   (select coalesce(json_object_agg(item, n), '{}'::json) from (
                select item, count(distinct sid) n from public.events
                where t >= p_since and ev = 'pdf' and item is not null group by item) x)
  );
end $$;

revoke all on function public.kuota(timestamptz) from public, anon;
grant execute on function public.kuota(timestamptz) to authenticated;

-- Cek: harus muncul 1 baris bernama "kuota".
select proname from pg_proc where proname = 'kuota';
