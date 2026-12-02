<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Titik Bogor</title>
</head>
<body style="margin:0;padding:24px;background:#fbf7f2;font-family:system-ui,-apple-system,'Segoe UI',Roboto,sans-serif;color:#2b211b;">
<div style="max-width:420px;margin:0 auto;background:#ffffff;border:1px solid #e6dcd1;border-radius:12px;padding:28px;">
    <h1 style="margin:0 0 12px;font-family:Georgia,serif;font-size:22px;color:#8a4b24;">Titik Bogor</h1>

    @if ($isReset)
        <p style="margin:0 0 16px;line-height:1.5;">Kamu meminta reset password. Masukkan kode ini di aplikasi:</p>
    @else
        <p style="margin:0 0 16px;line-height:1.5;">Selamat datang! Masukkan kode ini di aplikasi untuk memverifikasi emailmu:</p>
    @endif

    <p style="margin:0 0 16px;text-align:center;font-size:34px;font-weight:700;letter-spacing:8px;color:#2b211b;">{{ $code }}</p>

    <p style="margin:0 0 8px;line-height:1.5;color:#6f625a;font-size:14px;">Kode berlaku {{ $minutes }} menit dan hanya bisa dipakai sekali.</p>

    @if ($isReset)
        <p style="margin:0;line-height:1.5;color:#6f625a;font-size:14px;">Kalau bukan kamu yang memintanya, abaikan email ini. Passwordmu tidak berubah.</p>
    @else
        <p style="margin:0;line-height:1.5;color:#6f625a;font-size:14px;">Kalau kamu tidak mendaftar di Titik Bogor, abaikan email ini.</p>
    @endif
</div>
</body>
</html>
