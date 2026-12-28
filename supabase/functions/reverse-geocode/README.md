# Edge Function `reverse-geocode`

Mengubah koordinat `(latitude, longitude)` menjadi alamat singkat bahasa Indonesia menggunakan Nominatim (OpenStreetMap). Dipakai oleh `GeocodingService` pada platform Web, Windows, Linux, serta sebagai cadangan saat SDK native di Android/iOS/macOS gagal.

## Variabel Lingkungan Opsional (Supabase Secrets)

Tidak ada kunci wajib untuk Nominatim publik, namun jika diperlukan bisa diatur lewat:

```bash
supabase secrets set \
  GEOCODER_USER_AGENT="ASPIRA-LaporWarga/1.0 (kontak@contoh.id)" \
  NOMINATIM_BASE_URL="https://nominatim.openstreetmap.org"
```

## Deploy

```bash
supabase functions deploy reverse-geocode
```

## Contoh Permintaan & Respons

Permintaan (`POST`):

```json
{ "latitude": -6.9275, "longitude": 107.7215 }
```

Respons (`200 OK`):

```json
{ "address": "Jl. Merdeka 12, Desa Cantilan, Bandung" }
```

Bila alamat tidak ditemukan atau layanan eksternal gagal, respons mengembalikan `"address": null` agar pengiriman laporan tetap berjalan tanpa hambatan (`RANCANGAN.md §3.3`).
