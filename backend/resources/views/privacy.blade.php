<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Kebijakan privasi · Titik Bogor</title>
    <meta name="description" content="Data apa yang disimpan aplikasi Titik Bogor, untuk apa, dan apa yang bisa kamu lakukan.">
    <style>
        :root {
            --bg: #fbf7f2;
            --text: #2b211b;
            --muted: #6f625a;
            --accent: #8a4b24;
            --line: #e6dcd1;
        }
        @media (prefers-color-scheme: dark) {
            :root {
                --bg: #1c1713;
                --text: #efe6dc;
                --muted: #b3a498;
                --accent: #e0a070;
                --line: #3a312a;
            }
        }
        * { box-sizing: border-box; }
        body {
            margin: 0;
            background: var(--bg);
            color: var(--text);
            font: 17px/1.65 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
        }
        main { max-width: 42rem; margin: 0 auto; padding: 2.5rem 1rem 4rem; }
        h1, h2 { font-family: Georgia, "Times New Roman", serif; line-height: 1.25; }
        h1 { font-size: 2rem; margin: 0 0 .25rem; }
        h2 { font-size: 1.25rem; margin: 2.2rem 0 .5rem; padding-top: 1.2rem; border-top: 1px solid var(--line); }
        p, ul { margin: .6rem 0; }
        ul { padding-left: 1.3rem; }
        li { margin: .4rem 0; }
        a { color: var(--accent); }
        .muted { color: var(--muted); }
        footer { margin-top: 3rem; color: var(--muted); font-size: .9rem; }
    </style>
</head>
<body>
<main>
    <h1>Kebijakan privasi</h1>
    <p class="muted">Berlaku sejak 4 Desember 2026</p>

    <p>Titik Bogor membantumu menemukan tempat ngopi di Bogor dan mengumpulkan poin dari check-in. Halaman ini menjelaskan data apa yang kami simpan, untuk apa, dan apa yang bisa kamu lakukan.</p>

    <h2>Data yang kami simpan</h2>
    <ul>
        <li>Akun: nama, username, email, dan password. Password disimpan dalam bentuk hash, jadi tidak bisa kami baca.</li>
        <li>Kode verifikasi 6 digit yang kami kirim ke emailmu untuk memastikan alamat itu milikmu dan untuk reset password. Kode disimpan dalam bentuk hash, berlaku 15 menit, dan hanya bisa dipakai sekali.</li>
        <li>Check-in: tempat, waktu, posisi (lintang dan bujur) serta akurasi GPS dari ponselmu, dan tanda apakah ponselmu melaporkan lokasi palsu.</li>
        <li>Ulasan dan rating yang kamu tulis.</li>
        <li>Poin, badge, dan notifikasi di dalam aplikasi.</li>
        <li>Token perangkat untuk notifikasi push, jika kamu mengizinkan notifikasi.</li>
    </ul>

    <h2>Lokasimu</h2>
    <p>Aplikasi memakai lokasimu untuk menampilkan jarak, mengurutkan tempat terdekat, menghitung rute, dan memastikan kamu benar-benar ada di tempat saat check-in. Saat menjelajah atau melihat rute, lokasimu hanya dipakai untuk perhitungan itu dan tidak disimpan. Posisimu hanya disimpan ketika kamu check-in. Kamu bisa mencabut izin lokasi kapan saja lewat pengaturan ponsel. Tanpa izin itu kamu tetap bisa menjelajah, tetapi tidak bisa check-in.</p>

    <h2>Untuk apa data dipakai</h2>
    <ul>
        <li>Menjalankan fitur: check-in, poin, peringkat, badge, dan ulasan.</li>
        <li>Menjaga permainan tetap adil, misalnya mendeteksi lokasi palsu.</li>
        <li>Mengirim notifikasi tentang check-in, peringkat, badge, dan pengumuman.</li>
        <li>Kami tidak menjual datamu dan tidak menampilkan iklan.</li>
    </ul>

    <h2>Yang terlihat orang lain</h2>
    <p>Username, poin, dan peringkatmu tampil di papan peringkat. Ulasanmu tampil di halaman tempat bersama username-mu. Email, posisi check-in, dan riwayat check-inmu tidak ditampilkan ke pengguna lain.</p>

    <h2>Pihak ketiga</h2>
    <ul>
        <li>Gambar peta diambil dari penyedia peta (lihat halaman Kredit di aplikasi). Penyedia peta bisa melihat alamat IP dan area peta yang kamu buka.</li>
        <li>Untuk menghitung rute, titik awal dan tujuan dikirim lewat server kami ke OpenRouteService.</li>
        <li>Notifikasi push diantar oleh Firebase Cloud Messaging (Google) memakai token perangkatmu.</li>
        <li>Email berisi kode verifikasi dikirim lewat Gmail (Google), sehingga alamat emailmu dan isi email itu melewati layanan tersebut.</li>
        <li>Tombol "Buka di Google Maps" membuka aplikasi lain di ponselmu. Data yang kamu bagikan di sana tunduk pada kebijakan aplikasi itu.</li>
    </ul>

    <h2>Berapa lama data disimpan</h2>
    <ul>
        <li>Akun, check-in, ulasan, poin, dan badge disimpan sampai kamu menghapus akunmu.</li>
        <li>Posisi check-in yang lebih dari 90 hari dibulatkan sehingga hanya menunjukkan area kira-kira 1 km.</li>
        <li>Notifikasi yang sudah dibaca dihapus setelah 90 hari.</li>
        <li>Token perangkat yang tidak aktif selama 60 hari dihapus.</li>
        <li>Data pendaftaran yang belum dikonfirmasi dengan kode dari email dihapus setelah 24 jam. Akun baru dibuat setelah kodenya benar.</li>
    </ul>

    <h2>Kendalimu</h2>
    <ul>
        <li>Ubah nama dan username di Profil, tab Edit profil.</li>
        <li>Lupa password? Minta kode reset lewat emailmu di layar masuk.</li>
        <li>Ubah password di Profil, tab Keamanan.</li>
        <li>Hapus akun di Profil, tab Keamanan. Akunmu dan seluruh datanya dihapus permanen dan tidak bisa dikembalikan.</li>
    </ul>

    <h2>Keamanan</h2>
    <p>Data dikirim lewat koneksi terenkripsi (HTTPS). Akses ke panel admin dibatasi, dan tindakan admin dicatat.</p>

    <h2>Perubahan kebijakan</h2>
    <p>Jika kebijakan ini berubah, tanggal di atas ikut diperbarui dan perubahan penting diumumkan lewat aplikasi.</p>

    @if (filled($contactEmail))
        <h2>Pertanyaan</h2>
        <p>Ada pertanyaan tentang datamu? Hubungi kami di <a href="mailto:{{ $contactEmail }}">{{ $contactEmail }}</a>.</p>
    @endif

    <footer>Titik Bogor</footer>
</main>
</body>
</html>
