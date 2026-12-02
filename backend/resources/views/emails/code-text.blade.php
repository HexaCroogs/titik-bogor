@if ($isReset)
Kamu meminta reset password Titik Bogor. Masukkan kode ini di aplikasi:
@else
Selamat datang di Titik Bogor! Masukkan kode ini di aplikasi untuk memverifikasi emailmu:
@endif

{{ $code }}

Kode berlaku {{ $minutes }} menit dan hanya bisa dipakai sekali.
@if ($isReset)
Kalau bukan kamu yang memintanya, abaikan email ini. Passwordmu tidak berubah.
@else
Kalau kamu tidak mendaftar di Titik Bogor, abaikan email ini.
@endif
