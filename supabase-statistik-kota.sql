-- =====================================================================
-- Tambahan statistik: kota & provinsi pengunjung, dan wilayah yang dipilih.
-- Jalankan SETELAH supabase-statistik.sql. Aman dijalankan ulang.
-- Kota/provinsi adalah perkiraan dari jaringan internet; alamat IP TIDAK disimpan.
-- =====================================================================

alter table public.events add column if not exists kota text check (char_length(kota) <= 60);
alter table public.events add column if not exists prov text check (char_length(prov) <= 60);

alter table public.events drop constraint if exists events_ev_check;
alter table public.events add constraint events_ev_check
  check (ev in ('view','car','quote','wa','appt','td','video','pdf','route','wil'));

-- Cek: harus muncul kolom kota dan prov.
select column_name from information_schema.columns
where table_schema = 'public' and table_name = 'events' and column_name in ('kota','prov');
