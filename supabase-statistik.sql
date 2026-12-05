-- =====================================================================
-- Statistik pengunjung website Dani · Mitsubishi
-- Cara pakai: Supabase → SQL Editor → New query → tempel SEMUA isi file ini → Run.
-- Jalankan SETELAH supabase-setup.sql. Aman dijalankan ulang.
--
-- Yang dicatat: halaman yang dibuka, mobil yang dilihat, klik WhatsApp, janji temu,
-- video, brosur, asal kunjungan, dan jenis perangkat.
-- TIDAK dicatat: nama, nomor HP, alamat IP, atau lokasi pengunjung.
-- =====================================================================

create table if not exists public.events (
  id bigint generated always as identity primary key,
  t timestamptz not null default now(),
  vid text not null check (char_length(vid) between 6 and 40),
  sid text not null check (char_length(sid) between 6 and 40),
  ev text not null check (ev in ('view','car','quote','wa','appt','td','video','pdf','route')),
  pg text check (char_length(pg) <= 30),
  item text check (char_length(item) <= 80),
  ref text check (char_length(ref) <= 80),
  dev text check (dev in ('hp','tablet','desktop')),
  nw boolean not null default false
);
create index if not exists events_t_idx on public.events (t);

alter table public.events enable row level security;

-- Pengunjung hanya bisa MENGIRIM catatan baru (waktu diisi otomatis oleh server).
drop policy if exists "pengunjung kirim statistik" on public.events;
create policy "pengunjung kirim statistik" on public.events
  for insert to anon, authenticated
  with check (t > now() - interval '2 minutes' and t < now() + interval '2 minutes');

-- Hanya admin yang bisa membaca dan menghapus statistik.
drop policy if exists "admin baca statistik" on public.events;
create policy "admin baca statistik" on public.events
  for select to authenticated using (public.is_admin());
drop policy if exists "admin hapus statistik" on public.events;
create policy "admin hapus statistik" on public.events
  for delete to authenticated using (public.is_admin());

-- Cek: harus muncul 3 baris aturan.
select policyname, cmd from pg_policies
where schemaname = 'public' and tablename = 'events' order by policyname;
