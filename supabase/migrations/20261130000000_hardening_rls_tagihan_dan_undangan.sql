-- ============================================================================
-- HARDENING PRA-DEMO & PRA-RILIS KOSTARA:
-- 1. RLS pembayaran_insert_tenant: wajib status = 'menunggu_verifikasi' & pemeriksa_id is null
-- 2. RLS laporan_insert_member: wajib anggota aktif / penghuni jika fasilitas_kamar_id is null
-- 3. Kolom foto_url pada laporan_kerusakan + bucket storage 'foto-keluhan'
-- 4. Perbaikan pastikan_tagihan_aktif(): cegah tagihan ganda jika periode berjalan sudah ada (termasuk lunas)
-- 5. Perbaikan hapus_penyewaan_penghuni() & hapus_penghuni_tidak_aktif(): batalkan undangan lama
-- 6. Trigger diperbarui_pada pada public.maintenance & idempotensi policy storage
-- ============================================================================

-- 1. Perketat RLS insert pembayaran oleh penghuni
drop policy if exists "pembayaran_insert_tenant" on public.pembayaran;
create policy "pembayaran_insert_tenant"
on public.pembayaran for insert to authenticated
with check (
  pembayar_id = auth.uid()
  and public.is_tagihan_tenant(tagihan_id)
  and status = 'menunggu_verifikasi'
  and pemeriksa_id is null
);

-- 2. Perketat RLS insert laporan_kerusakan (wajib penghuni/anggota kos aktif)
create or replace function public.is_any_kos_member()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.anggota_kos a
    where a.pengguna_id = auth.uid()
      and a.status = 'aktif'
  ) or exists (
    select 1
    from public.penyewaan p
    where p.penghuni_id = auth.uid()
      and p.status in ('aktif', 'menunggu_mulai')
  );
$$;

drop policy if exists "laporan_insert_member" on public.laporan_kerusakan;
create policy "laporan_insert_member"
on public.laporan_kerusakan for insert to authenticated
with check (
  pelapor_id = auth.uid()
  and (
    (fasilitas_kamar_id is null and public.is_any_kos_member())
    or (fasilitas_kamar_id is not null and public.is_fasilitas_kamar_member(fasilitas_kamar_id))
  )
);

-- 3. Tambah kolom foto_url pada laporan_kerusakan + bucket foto-keluhan
alter table public.laporan_kerusakan
  add column if not exists foto_url text;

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

drop policy if exists "foto_keluhan_insert_own" on storage.objects;
create policy "foto_keluhan_insert_own"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'foto-keluhan'
  and (storage.foldername(name))[1] = auth.uid()::text
  and public.is_any_kos_member()
);

drop policy if exists "foto_keluhan_delete_own" on storage.objects;
create policy "foto_keluhan_delete_own"
on storage.objects for delete to authenticated
using (
  bucket_id = 'foto-keluhan'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- 4. Perbaikan pastikan_tagihan_aktif(): cegah tagihan ganda jika periode berjalan sudah terbit/lunas
create or replace function public.pastikan_tagihan_aktif()
returns table (
  id uuid,
  penyewaan_id uuid,
  periode_mulai date,
  periode_selesai date,
  tanggal_jatuh_tempo date,
  jumlah_tagihan numeric,
  status text
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_penyewaan record;
  v_mulai date;
  v_selesai date;
  v_jatuh_tempo date;
  v_tagihan_id uuid;
  v_sudah_ada_periode_ini boolean := false;
begin
  if v_uid is null then
    return;
  end if;

  select p.id, p.tanggal_mulai, p.tanggal_selesai, p.harga_sewa_disepakati, km.harga_sewa_bulanan
  into v_penyewaan
  from public.penyewaan p
  join public.kamar km on km.id = p.kamar_id
  where p.penghuni_id = v_uid
    and p.status in ('aktif', 'menunggu_mulai')
  order by p.tanggal_mulai desc
  limit 1;

  if v_penyewaan.id is null then
    return;
  end if;

  -- Cek apakah sudah ada tagihan yang masih perlu dibayar
  select t.id
  into v_tagihan_id
  from public.tagihan t
  where t.penyewaan_id = v_penyewaan.id
    and t.status in ('belum_bayar', 'terlambat', 'dibayar_sebagian')
  order by t.tanggal_jatuh_tempo asc
  limit 1;

  if v_tagihan_id is null then
    -- Cek apakah periode berjalan sudah punya tagihan (misal sudah lunas)
    select exists (
      select 1
      from public.tagihan t
      where t.penyewaan_id = v_penyewaan.id
        and t.status <> 'dibatalkan'
        and t.periode_mulai <= current_date
        and t.periode_selesai > current_date
    )
    into v_sudah_ada_periode_ini;

    if v_sudah_ada_periode_ini then
      -- Periode bulan ini sudah lunas; jangan terbitkan tagihan ganda.
      return;
    end if;

    v_mulai := date_trunc('month', current_date)::date;
    v_selesai := (v_mulai + interval '1 month')::date;
    v_jatuh_tempo := (v_mulai + interval '10 days')::date;

    insert into public.tagihan (
      penyewaan_id,
      periode_mulai,
      periode_selesai,
      tanggal_jatuh_tempo,
      jumlah_tagihan,
      status
    ) values (
      v_penyewaan.id,
      v_mulai,
      v_selesai,
      v_jatuh_tempo,
      coalesce(nullif(v_penyewaan.harga_sewa_disepakati, 0), v_penyewaan.harga_sewa_bulanan, 0),
      'belum_bayar'
    )
    on conflict (penyewaan_id, periode_mulai, periode_selesai) do update
      set jumlah_tagihan = excluded.jumlah_tagihan
    returning public.tagihan.id into v_tagihan_id;
  end if;

  return query
  select
    t.id,
    t.penyewaan_id,
    t.periode_mulai,
    t.periode_selesai,
    t.tanggal_jatuh_tempo,
    t.jumlah_tagihan,
    t.status
  from public.tagihan t
  where t.id = v_tagihan_id;
end;
$$;

grant execute on function public.pastikan_tagihan_aktif() to authenticated;

-- 5. Perbaikan hapus_penyewaan_penghuni(): ikut batalkan undangan lama penghuni
create or replace function public.hapus_penyewaan_penghuni(p_penyewaan_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_kos_id uuid;
  v_penghuni_id uuid;
  v_email text;
begin
  select km.kos_id, p.penghuni_id
  into v_kos_id, v_penghuni_id
  from public.penyewaan p
  join public.kamar km on km.id = p.kamar_id
  where p.id = p_penyewaan_id;

  if v_kos_id is null then
    return;
  end if;

  if not public.is_kos_owner(v_kos_id) then
    raise exception 'Tidak memiliki izin untuk menghapus penghuni ini.';
  end if;

  select email into v_email
  from public.pengguna
  where id = v_penghuni_id;

  delete from public.pembayaran
  where tagihan_id in (
    select t.id from public.tagihan t where t.penyewaan_id = p_penyewaan_id
  );

  delete from public.tagihan where penyewaan_id = p_penyewaan_id;
  delete from public.penyewaan where id = p_penyewaan_id;

  delete from public.anggota_kos ak
  where ak.kos_id = v_kos_id
    and ak.peran = 'penghuni'
    and ak.pengguna_id = v_penghuni_id
    and not exists (
      select 1
      from public.penyewaan p2
      join public.kamar km2 on km2.id = p2.kamar_id
      where km2.kos_id = v_kos_id
        and p2.penghuni_id = v_penghuni_id
        and p2.status in ('aktif', 'menunggu_mulai')
    );

  -- Batalkan undangan lama agar token lama tidak bisa dipakai mengaktifkan kembali kamar
  if v_email is not null and trim(v_email) <> '' then
    update public.undangan_penghuni
    set status = 'dibatalkan'
    where kos_id = v_kos_id
      and lower(email_tujuan) = lower(trim(v_email))
      and status in ('menunggu', 'diterima');
  end if;
end;
$$;

grant execute on function public.hapus_penyewaan_penghuni(uuid) to authenticated;

-- 6. Trigger diperbarui_pada pada public.maintenance & pastikan policy storage idempoten
drop trigger if exists trg_maintenance_diperbarui_pada on public.maintenance;
create trigger trg_maintenance_diperbarui_pada
before update on public.maintenance
for each row execute function public.set_diperbarui_pada();

drop policy if exists "kostara_storage_public_read" on storage.objects;
create policy "kostara_storage_public_read"
on storage.objects for select to public
using (bucket_id in ('foto-profil', 'foto-kamar', 'bukti-pembayaran'));

notify pgrst, 'reload schema';
