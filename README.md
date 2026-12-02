<p align="center">
  <img
    src="https://github.com/user-attachments/assets/025531b7-16cb-4629-8a7e-b836abdf85e6"
    alt="KOSTARA — Aplikasi Manajemen Kos Berbasis Flutter"
    width="100%"
  />
</p>

<h1 align="center">KOSTARA</h1>

<p align="center">
  <strong>Aplikasi manajemen kos modern berbasis Flutter &amp; Supabase untuk Pemilik (Admin) dan Penghuni (Tenant).</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-%5E3.13.3-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Supabase-PostgreSQL%20%2B%20Auth%20%2B%20Realtime-3ECF8E?style=flat-square&logo=supabase&logoColor=white" alt="Supabase" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web-854836?style=flat-square" alt="Platform" />
  <img src="https://img.shields.io/badge/Bahasa-Indonesia%20%7C%20English-FFB22C?style=flat-square" alt="Bilingual ID/EN" />
</p>

<p align="center">
  <a href="#tentang-proyek">Tentang</a> •
  <a href="#fitur-utama">Fitur Utama</a> •
  <a href="#teknologi">Teknologi</a> •
  <a href="#struktur-proyek">Struktur Proyek</a> •
  <a href="#cara-menjalankan">Cara Menjalankan</a> •
  <a href="#autentikasi--peran">Autentikasi</a> •
  <a href="#pengujian">Pengujian</a> •
  <a href="#keamanan">Keamanan</a>
</p>

---

## Tentang Proyek

**KOSTARA** adalah aplikasi mobile manajemen rumah kos yang menyatukan pengelolaan operasional pemilik kos dan kebutuhan harian penghuni dalam satu ekosistem real-time. Dibangun dengan arsitektur berlapis (*layered architecture*), antarmuka hangat khas KOSTARA (`#FFF7D4`, `#854836`, `#FFB22C`), animasi *native splash* K-House di Android 12+, serta backend PostgreSQL + Row-Level Security (RLS) melalui **Supabase**.

---

## Fitur Utama

### Portal Pemilik (Admin)
- **Dashboard & Analitik Real-time** — Ringkasan penghuni aktif, pemasukan bulanan/mingguan dengan grafik interaktif, serta daftar pembayaran menunggu verifikasi.
- **Manajemen Kamar & Master Fasilitas** — Tambah/edit detail kamar, harga sewa, foto kamar, serta pengelolaan fasilitas kamar dengan daftar master dinamis.
- **Manajemen Penghuni & Token Akses** — Pendaftaran penghuni baru melalui Edge Function Supabase dengan pembuatan token akses otomatis.
- **Verifikasi Pembayaran** — Tinjau bukti transfer penghuni, setujui atau tolak pembayaran, dan pantau status tagihan bulanan secara otomatis.
- **Penanganan Keluhan & Maintenance** — Kelola laporan kerusakan penghuni lengkap dengan unggah foto bukti penyelesaian serta penjadwalan maintenance berkala.

### Portal Penghuni (Tenant)
- **Beranda & Ringkasan Tagihan** — Status sewa, tagihan aktif, tanggal jatuh tempo, detail kamar & fasilitas, serta ringkasan aktivitas terbaru.
- **Pembayaran & Riwayat** — Unggah bukti transfer langsung dari galeri/kamera dan pantau seluruh riwayat pembayaran terverifikasi.
- **Pengajuan Keluhan** — Laporkan kendala fasilitas beserta foto pendukung dan pantau progres hingga foto bukti selesai dari pemilik kos.
- **Kalender Interaktif** — Lihat jadwal jatuh tempo pembayaran, jadwal maintenance, dan agenda kos pada satu kalender terpadu.
- **Kelola Profil & Token Read-Only** — Perbarui data pribadi & foto profil, serta lihat **Token Akses** akun secara aman (*read-only* dengan toggle tampil/sembunyi).

### Pengalaman & Preferensi
- **Notifikasi Real-time & Terjadwal** — Notifikasi lokal Android yang terhubung ke stream Supabase dengan kontrol izin perangkat serta filter kategori (*Pembayaran & Tagihan*, *Keluhan & Kerusakan*, *Maintenance & Info*).
- **Dukungan Multibahasa (Indonesia ↔ English)** — Pemilih bahasa persisten (`SharedPreferences`) yang langsung memperbarui antarmuka dan format tanggal tanpa restart.
- **Profil Minimalis & Zoom Foto** — Pratinjau foto profil layar penuh dengan gestur zoom.
- **Native Splash Screen K-House** — Animasi vektor asli Android 12+ (`AnimatedVectorDrawable`) dengan jendela emas berirama.

---

## Teknologi

| Kategori | Paket / Layanan | Kegunaan |
| :--- | :--- | :--- |
| **Framework** | `flutter` (`sdk ^3.13.3`) | UI lintas platform & animasi |
| **Backend & DB** | `supabase_flutter` | Auth, PostgreSQL, Storage, Realtime, Edge Functions |
| **State Management** | `provider`, `ChangeNotifier` | Reaktivitas ViewModel, preferensi bahasa & notifikasi |
| **Notifikasi Lokal** | `flutter_local_notifications`, `timezone` | Notifikasi perangkat & pengingat terjadwal (WIB) |
| **Deep Linking** | `app_links` | Callback OAuth Google (`kostara://login-callback`) & reset sandi (`kostara://reset-password`) |
| **Media & Penyimpanan** | `image_picker`, `shared_preferences` | Unggah foto profil/kamar/bukti bayar & persistensi lokal |
| **Tipografi & Format** | `google_fonts`, `intl`, `flutter_dotenv` | Tipografi konsisten, format rupiah/tanggal, konfigurasi `.env` |

---

## Struktur Proyek

```text
KOSTARA/
├── android/                  # Konfigurasi Android, ikon, & native animated splash (AVD)
├── assets/                   # Logo KOSTARA dan aset gambar statis
├── lib/
│   ├── config/               # Konfigurasi app, locale (ID/EN), dan inisialisasi Supabase
│   ├── data/
│   │   ├── model/            # Model serialisasi data
│   │   ├── repositories/     # Akses tabel & view Supabase per domain
│   │   └── services/         # Auth, notifikasi lokal, image picker, sesi token
│   ├── domain/               # Model bisnis inti (Kamar, Penghuni, Pembayaran, Profil, dll.)
│   ├── routing/              # Definisi nama route & AppRouter
│   ├── ui/
│   │   ├── core/             # Tema, motion kit, confirm dialog, floating bottom nav, form kit
│   │   ├── auth/             # Landing, Login (Admin & Penghuni), Reset Password
│   │   ├── admin_dashboard/  # Dashboard analitik pemilik
│   │   ├── dashboard/        # Dashboard penghuni
│   │   ├── kamar/            # Daftar, tambah, & edit kamar
│   │   ├── fasilitas_kamar/  # Pengelolaan fasilitas & edit maintenance
│   │   ├── penghuni/         # Daftar & form tambah penghuni
│   │   ├── pembayaran/       # Tagihan, bukti bayar, verifikasi, & riwayat
│   │   ├── keluhan/          # Pengajuan & penanganan keluhan
│   │   ├── maintenance/      # Jadwal perawatan kos
│   │   ├── kalender/         # Kalender agenda & pengingat interaktif
│   │   └── profil/           # Profil, kelola profil, pengaturan notifikasi, & pemilih bahasa
│   └── utils/                # Formatter mata uang/tanggal dan validator
├── supabase/
│   ├── functions/            # Edge Functions (`tambah-penghuni`)
│   ├── migrations/           # Migrasi SQL skema, RLS, trigger, view, & storage bucket
│   └── README.md             # Dokumentasi teknis database & storage Supabase
└── test/                     # Unit & widget tests (`widget_test.dart`)
```

---

## Cara Menjalankan

### Prasyarat
- **Flutter SDK** (Dart SDK `^3.13.3`)
- **Android Studio / Xcode** atau emulator/perangkat fisik
- Proyek **Supabase** aktif (URL & Publishable/Anon Key)

### Langkah Instalasi

1. **Clone repository**

   ```bash
   git clone https://github.com/EvanSimbolon/KOSTARA.git
   cd KOSTARA
   ```

2. **Install dependensi Flutter**

   ```bash
   flutter pub get
   ```

3. **Konfigurasi file environment (`.env`)**

   Salin file contoh lalu isi kredensial proyek Supabase Anda (*Project Settings → API*):

   ```bash
   # macOS / Linux
   cp .env.example .env

   # Windows (PowerShell)
   Copy-Item .env.example .env
   ```

   ```env
   SUPABASE_URL=https://<project-ref>.supabase.co
   SUPABASE_PUBLISHABLE_KEY=<publishable-anon-key>
   ```

   > **Catatan:** File `.env` sudah masuk `.gitignore` dan tidak ikut ter-commit. Alternatif tanpa `.env` dapat menggunakan `--dart-define`:
   >
   > ```bash
   > flutter run \
   >   --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
   >   --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-anon-key>
   > ```

4. **Terapkan skema & migrasi database Supabase**

   Gunakan **Supabase CLI** untuk mendorong seluruh file migrasi di `supabase/migrations/`:

   ```bash
   supabase link --project-ref <project-ref>
   supabase db push
   ```

   Panduan rinci tabel, view (`v_kamar_ketersediaan`, `v_penghuni_aktif`, `v_riwayat_pembayaran`), storage bucket, dan Edge Function tersedia di [`supabase/README.md`](supabase/README.md).

5. **Jalankan aplikasi**

   ```bash
   flutter run
   ```

   Atau pilih *flavor* entrypoint tertentu:

   ```bash
   flutter run -t lib/main_development.dart
   flutter run -t lib/main_staging.dart
   ```

---

## Autentikasi & Peran

| Peran | Metode Masuk | Fitur Akun |
| :--- | :--- | :--- |
| **Pemilik (Admin)** | Email & Kata Sandi, atau **Google Sign-In** (`kostara://login-callback`) | Pendaftaran akun pemilik baru, ubah kata sandi, & lupa kata sandi via tautan email (`kostara://reset-password`) |
| **Penghuni (Tenant)** | Email / No. HP terdaftar & **Token Akses** dari pemilik kos | Penghuni didaftarkan pemilik kos; nomor HP otomatis dinormalkan ke format internal; token dapat dilihat (*read-only*) di menu **Kelola Profil** |

- Akses peran diverifikasi dari tabel `anggota_kos` dengan `status = 'aktif'` (`pemilik` → Dashboard Admin, `penghuni` → Dashboard Penghuni).
- Sesi login tersimpan otomatis oleh Supabase sehingga saat aplikasi dibuka ulang pengguna langsung diarahkan ke dashboard sesuai perannya.

---

## Pengujian

Jalankan analisis statis dan seluruh *unit & widget tests* sebelum membuat PR atau rilis:

```bash
flutter analyze
flutter test
```

Cakupan pengujian di [`test/widget_test.dart`](test/widget_test.dart) mencakup rendering layar utama, routing, model pembayaran, *reduced-motion pressable*, navigasi bawah, zoom foto profil, persistensi & filter notifikasi, dialog konfirmasi, pemilih bahasa ID/EN, tampilan token *read-only*, serta regresi dialog daftar/lupa kata sandi admin.

---

## Keamanan

- Gunakan **hanya** `SUPABASE_PUBLISHABLE_KEY` (anon/publishable key) di sisi klien Flutter.
- **Jangan pernah** menaruh `service_role` key, secret key, atau password database di dalam kode klien maupun repository Git.
- **Row-Level Security (RLS)** wajib aktif di seluruh tabel Supabase agar setiap pengguna hanya dapat mengakses data sesuai keanggotaan kos dan perannya.
