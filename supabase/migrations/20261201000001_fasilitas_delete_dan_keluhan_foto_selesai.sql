-- ============================================================================
-- REVISI TAMBAHAN:
-- 1. Policy DELETE pada public.jenis_fasilitas agar pemilik kos dapat mengelola
--    daftar master fasilitas (tambah, ubah, hapus).
-- 2. Kolom foto_selesai_url pada public.laporan_kerusakan untuk bukti foto
--    penyelesaian keluhan yang WAJIB diunggah Admin saat status diubah ke 'selesai'.
-- 3. Policy storage bucket 'foto-keluhan' agar pemilik kos (Admin) dapat mengunggah
--    dan memperbarui foto bukti penyelesaian keluhan (folder selesai/...).
-- ============================================================================

-- 1. Policy DELETE master jenis_fasilitas oleh pemilik kos
drop policy if exists "jenis_fasilitas_delete_owner" on public.jenis_fasilitas;
create policy "jenis_fasilitas_delete_owner"
on public.jenis_fasilitas for delete to authenticated
using (public.is_any_kos_owner());

-- 2. Tambah kolom foto_selesai_url pada tabel laporan_kerusakan
alter table public.laporan_kerusakan
  add column if not exists foto_selesai_url text;

-- 3. Pastikan bucket foto-keluhan tersedia & izinkan Admin upload foto bukti penyelesaian
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'foto-keluhan',
  'foto-keluhan',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
  set public = true,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "foto_keluhan_public_read" on storage.objects;
create policy "foto_keluhan_public_read"
on storage.objects for select to public
using (bucket_id = 'foto-keluhan');

drop policy if exists "foto_keluhan_insert_owner" on storage.objects;
create policy "foto_keluhan_insert_owner"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'foto-keluhan'
  and (storage.foldername(name))[1] = 'selesai'
  and public.is_any_kos_owner()
);

drop policy if exists "foto_keluhan_update_owner" on storage.objects;
create policy "foto_keluhan_update_owner"
on storage.objects for update to authenticated
using (
  bucket_id = 'foto-keluhan'
  and (storage.foldername(name))[1] = 'selesai'
  and public.is_any_kos_owner()
)
with check (
  bucket_id = 'foto-keluhan'
  and (storage.foldername(name))[1] = 'selesai'
  and public.is_any_kos_owner()
);

notify pgrst, 'reload schema';
