-- ============================================================================
-- PERBAIKAN ISSUES #7–#11 KOSTARA:
-- 1. Policy INSERT jenis_fasilitas agar pemilik kos dapat menambah fasilitas manual (#8)
-- 2. Logika jatuh tempo tagihan = 1 bulan sejak awal masuk sewa (bukan H+7) (#10)
-- 3. Pembatasan pembayaran 1x per tagihan/periode (partial unique index) (#10)
-- 4. Policy DELETE pembayaran pending (untuk rollback bila upload foto gagal)
--    & policy UPDATE storage bukti-pembayaran (#10)
-- 5. Perketat policy storage foto-maintenance agar edit foto tersimpan mulus (#9)
-- ============================================================================

-- 1. Izinkan pemilik kos menambah jenis_fasilitas baru secara manual
create or replace function public.is_any_kos_owner()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.kos k where k.pemilik_id = auth.uid()
  ) or exists (
    select 1 from public.anggota_kos a
    where a.pengguna_id = auth.uid()
      and a.peran = 'pemilik'
      and a.status = 'aktif'
  );
$$;

drop policy if exists "jenis_fasilitas_insert_owner" on public.jenis_fasilitas;
create policy "jenis_fasilitas_insert_owner"
on public.jenis_fasilitas for insert to authenticated
with check (public.is_any_kos_owner());

drop policy if exists "jenis_fasilitas_update_owner" on public.jenis_fasilitas;
create policy "jenis_fasilitas_update_owner"
on public.jenis_fasilitas for update to authenticated
using (public.is_any_kos_owner())
with check (public.is_any_kos_owner());

-- 2. Perbaiki logika jatuh tempo tagihan: 1 bulan (30 hari) sejak awal masuk sewa
create or replace function public.auto_buat_tagihan_penyewaan()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_mulai date;
  v_selesai date;
  v_jatuh_tempo date;
begin
  if new.status not in ('aktif', 'menunggu_mulai') then
    return new;
  end if;

  v_mulai := coalesce(new.tanggal_mulai, current_date);
  v_selesai := case
    when new.tanggal_selesai is not null and new.tanggal_selesai > v_mulai
      then new.tanggal_selesai
    else (v_mulai + interval '1 month')::date
  end;
  -- Jatuh tempo = 1 bulan (30 hari) sejak tanggal mulai sewa
  v_jatuh_tempo := (v_mulai + interval '1 month')::date;

  insert into public.tagihan (
    penyewaan_id,
    periode_mulai,
    periode_selesai,
    tanggal_jatuh_tempo,
    jumlah_tagihan,
    status
  ) values (
    new.id,
    v_mulai,
    v_selesai,
    v_jatuh_tempo,
    coalesce(new.harga_sewa_disepakati, 0),
    'belum_bayar'
  )
  on conflict (penyewaan_id, periode_mulai, periode_selesai) do nothing;

  return new;
end;
$$;

-- Perbaiki RPC pastikan_tagihan_aktif(): periode & jatuh tempo mengikuti awal masuk sewa (+1 bulan)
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
  v_bulan_berlalu integer := 0;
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
    -- Hitung periode bulanan berdasarkan tanggal_mulai sewa
    v_mulai := coalesce(v_penyewaan.tanggal_mulai, current_date);
    if current_date > v_mulai then
      v_bulan_berlalu :=
        (extract(year from age(current_date, v_mulai))::integer * 12) +
        extract(month from age(current_date, v_mulai))::integer;
      v_mulai := (v_mulai + make_interval(months => v_bulan_berlalu))::date;
    end if;
    v_selesai := (v_mulai + interval '1 month')::date;
    v_jatuh_tempo := v_selesai;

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
      return;
    end if;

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

-- Perbaiki tagihan eksisting yang belum lunas yang jatuh temponya masih H+7 agar menjadi H+1 bulan (30 hari)
update public.tagihan
set tanggal_jatuh_tempo = (periode_mulai + interval '1 month')::date
where status in ('belum_bayar', 'terlambat', 'dibayar_sebagian')
  and tanggal_jatuh_tempo < (periode_mulai + interval '28 days')::date;

-- 3. Cegah duplikasi pembayaran dalam 1 tagihan/periode (hanya boleh 1 pembayaran aktif/lunas per tagihan)
-- Bersihkan duplikasi lama jika ada (pertahankan pembayaran terbaru) sebelum buat index
with ranked as (
  select
    id,
    row_number() over (
      partition by tagihan_id
      order by
        case when status = 'terverifikasi' then 0 else 1 end,
        dibayar_pada desc,
        dibuat_pada desc
    ) as rn
  from public.pembayaran
  where status in ('menunggu_verifikasi', 'terverifikasi')
)
update public.pembayaran
set status = 'ditolak',
    catatan = coalesce(catatan, 'Duplikat otomatis dibatalkan')
where id in (select id from ranked where rn > 1);

create unique index if not exists idx_pembayaran_unik_per_tagihan_aktif
  on public.pembayaran (tagihan_id)
  where status in ('menunggu_verifikasi', 'terverifikasi');

-- 4. Izinkan penghuni rollback (hapus) baris pembayaran miliknya yang masih menunggu_verifikasi
--    jika proses upload foto bukti gagal, serta izinkan upsert pada storage bukti-pembayaran.
drop policy if exists "pembayaran_delete_own_pending" on public.pembayaran;
create policy "pembayaran_delete_own_pending"
on public.pembayaran for delete to authenticated
using (
  pembayar_id = auth.uid()
  and status = 'menunggu_verifikasi'
);

drop policy if exists "bukti_pembayaran_update_own" on storage.objects;
create policy "bukti_pembayaran_update_own"
on storage.objects for update to authenticated
using (
  bucket_id = 'bukti-pembayaran'
  and exists (
    select 1
    from public.pembayaran pb
    where pb.id::text = (storage.foldername(name))[1]
      and pb.pembayar_id = auth.uid()
  )
)
with check (
  bucket_id = 'bukti-pembayaran'
  and exists (
    select 1
    from public.pembayaran pb
    where pb.id::text = (storage.foldername(name))[1]
      and pb.pembayar_id = auth.uid()
  )
);

-- 5. Pastikan bucket foto-maintenance dan seluruh policy CRUD-nya aktif
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'foto-maintenance',
  'foto-maintenance',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
  set public = true,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "foto_maintenance_public_read" on storage.objects;
create policy "foto_maintenance_public_read"
on storage.objects for select to public
using (bucket_id = 'foto-maintenance');

drop policy if exists "foto_maintenance_insert_owner" on storage.objects;
create policy "foto_maintenance_insert_owner"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'foto-maintenance'
  and case
    when (storage.foldername(name))[1] ~ '^[0-9a-fA-F-]{36}$'
    then public.is_kamar_owner(((storage.foldername(name))[1])::uuid)
    else false
  end
);

drop policy if exists "foto_maintenance_update_owner" on storage.objects;
create policy "foto_maintenance_update_owner"
on storage.objects for update to authenticated
using (
  bucket_id = 'foto-maintenance'
  and case
    when (storage.foldername(name))[1] ~ '^[0-9a-fA-F-]{36}$'
    then public.is_kamar_owner(((storage.foldername(name))[1])::uuid)
    else false
  end
)
with check (
  bucket_id = 'foto-maintenance'
  and case
    when (storage.foldername(name))[1] ~ '^[0-9a-fA-F-]{36}$'
    then public.is_kamar_owner(((storage.foldername(name))[1])::uuid)
    else false
  end
);

notify pgrst, 'reload schema';
