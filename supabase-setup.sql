-- =====================================================================
-- Pengaturan Supabase untuk website Dani · Sales Executive Mitsubishi
-- Cara pakai: Supabase → SQL Editor → New query → tempel SEMUA isi file ini → Run.
-- Aman dijalankan ulang.
--
-- GANTI email di bagian 1 dengan email yang dipakai login dasbor.
-- =====================================================================

-- 1. DAFTAR ADMIN: hanya email di tabel ini yang boleh mengubah isi website
--    dan membaca data lead. Email lain tidak bisa, walaupun punya akun.
create table if not exists public.admins (
  email text primary key
);
alter table public.admins enable row level security;
drop policy if exists "admin lihat dirinya" on public.admins;
create policy "admin lihat dirinya" on public.admins
  for select to authenticated using (email = auth.jwt() ->> 'email');

insert into public.admins (email) values ('GANTI_DENGAN_EMAIL@gmail.com')
  on conflict do nothing;

create or replace function public.is_admin() returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins where email = auth.jwt() ->> 'email');
$$;

-- 2. ISI WEBSITE: semua teks, harga, daftar mobil, video, mitra, dsb.
--    Dibaca semua pengunjung, hanya bisa diubah admin.
create table if not exists public.site_config (
  id int primary key default 1 check (id = 1),
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.site_config enable row level security;
drop policy if exists "semua boleh baca isi" on public.site_config;
create policy "semua boleh baca isi" on public.site_config
  for select to anon, authenticated using (true);
drop policy if exists "admin ubah isi" on public.site_config;
create policy "admin ubah isi" on public.site_config
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
insert into public.site_config (id) values (1) on conflict do nothing;

-- 3. LEAD & JANJI TEMU: pengunjung hanya bisa MENGIRIM, tidak bisa membaca.
--    Hanya admin yang bisa melihat, mengubah status, dan menghapus.
create table if not exists public.leads (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  nama text not null check (char_length(nama) between 1 and 80),
  wa text not null check (char_length(wa) between 6 and 20),
  mobil text check (char_length(mobil) <= 80),
  sumber text check (char_length(sumber) <= 40),
  keperluan text check (char_length(keperluan) <= 60),
  jadwal timestamptz,
  status text not null default 'Baru' check (char_length(status) <= 20),
  follow_up date,
  catatan text check (char_length(catatan) <= 500)
);
alter table public.leads enable row level security;
drop policy if exists "pengunjung kirim lead" on public.leads;
create policy "pengunjung kirim lead" on public.leads
  for insert to anon, authenticated
  with check (status = 'Baru' and catatan is null and follow_up is null);
drop policy if exists "admin kelola lead" on public.leads;
create policy "admin kelola lead" on public.leads
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- 4. PENYIMPANAN FILE (foto, PDF, foto 360°, model 3D)
--    Semua orang bisa melihat file; hanya admin yang bisa unggah/ganti/hapus.
insert into storage.buckets (id, name, public, file_size_limit)
  values ('media', 'media', true, 52428800)
  on conflict (id) do update set public = true, file_size_limit = 52428800;

drop policy if exists "admin lihat file" on storage.objects;
create policy "admin lihat file" on storage.objects
  for select to authenticated using (bucket_id = 'media' and public.is_admin());
drop policy if exists "admin unggah file" on storage.objects;
create policy "admin unggah file" on storage.objects
  for insert to authenticated with check (bucket_id = 'media' and public.is_admin());
drop policy if exists "admin ganti file" on storage.objects;
create policy "admin ganti file" on storage.objects
  for update to authenticated using (bucket_id = 'media' and public.is_admin());
drop policy if exists "admin hapus file" on storage.objects;
create policy "admin hapus file" on storage.objects
  for delete to authenticated using (bucket_id = 'media' and public.is_admin());

-- Selesai. Cek hasilnya: harus muncul 1 baris berisi email admin.
select email as admin_terdaftar from public.admins;
