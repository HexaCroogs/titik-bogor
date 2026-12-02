/// Indonesian copy for the credits and privacy pages.
abstract final class AboutStrings {
  // Profile links
  static const aboutHeading = 'Tentang aplikasi';
  static const creditsTitle = 'Kredit dan lisensi';
  static const privacyTitle = 'Kebijakan privasi';

  // Credits
  static const creditsMapHeading = 'Data peta dan tempat';
  static const creditsMapBody =
      'Peta, jalan, dan data tempat ngopi berasal dari OpenStreetMap, '
      'dan tersedia di bawah lisensi Open Database License (ODbL).';
  static const creditsMapAttribution = '\u00A9 kontributor OpenStreetMap';
  static const creditsMapLink = 'openstreetmap.org/copyright';
  static const creditsMapUrl = 'https://www.openstreetmap.org/copyright';

  static const creditsTilesHeading = 'Gambar peta';
  static const creditsTilesBody = 'Gambar peta disediakan oleh:';

  static const creditsRouteHeading = 'Rute';
  static const creditsRouteBody =
      'Rute dihitung oleh OpenRouteService (HeiGIT), memakai data jalan OpenStreetMap.';
  static const creditsRouteLink = 'openrouteservice.org';
  static const creditsRouteUrl = 'https://openrouteservice.org';

  static const creditsPushHeading = 'Notifikasi';
  static const creditsPushBody = 'Notifikasi push dikirim lewat Firebase Cloud Messaging (Google).';

  static const creditsFontsHeading = 'Font';
  static const creditsFontsBody =
      'Fraunces, Inter, dan JetBrains Mono, di bawah SIL Open Font License 1.1.';

  static const creditsLibrariesHeading = 'Pustaka sumber terbuka';
  static const creditsLibrariesBody =
      'Aplikasi ini dibuat dengan Flutter dan pustaka sumber terbuka lainnya.';
  static const licensesButton = 'Lihat semua lisensi';

  // Privacy policy
  static const privacyUpdated = 'Berlaku sejak 4 Desember 2026';
  static const privacyIntro =
      'Titik Bogor membantumu menemukan tempat ngopi di Bogor dan mengumpulkan poin dari check-in. '
      'Halaman ini menjelaskan data apa yang kami simpan, untuk apa, dan apa yang bisa kamu lakukan.';

  static const privacyDataHeading = 'Data yang kami simpan';
  static const privacyDataBullets = [
    'Akun: nama, username, email, dan password. Password disimpan dalam bentuk hash, jadi tidak bisa kami baca.',
    'Kode verifikasi: kode 6 digit untuk memverifikasi email dan mengatur ulang password. Kode disimpan dalam bentuk hash dan berlaku 15 menit.',
    'Check-in: tempat, waktu, posisi (lintang dan bujur) serta akurasi GPS dari ponselmu, dan tanda apakah ponselmu melaporkan lokasi palsu.',
    'Ulasan dan rating yang kamu tulis.',
    'Poin, badge, dan notifikasi di dalam aplikasi.',
    'Token perangkat untuk notifikasi push, jika kamu mengizinkan notifikasi.',
  ];

  static const privacyLocationHeading = 'Lokasimu';
  static const privacyLocationBody =
      'Aplikasi memakai lokasimu untuk menampilkan jarak, mengurutkan tempat terdekat, menghitung rute, '
      'dan memastikan kamu benar-benar ada di tempat saat check-in. '
      'Saat menjelajah atau melihat rute, lokasimu hanya dipakai untuk perhitungan itu dan tidak disimpan. '
      'Posisimu hanya disimpan ketika kamu check-in. '
      'Kamu bisa mencabut izin lokasi kapan saja lewat pengaturan ponsel. Tanpa izin itu kamu tetap bisa menjelajah, tetapi tidak bisa check-in.';

  static const privacyUseHeading = 'Untuk apa data dipakai';
  static const privacyUseBullets = [
    'Menjalankan fitur: check-in, poin, peringkat, badge, dan ulasan.',
    'Menjaga permainan tetap adil, misalnya mendeteksi lokasi palsu.',
    'Mengirim notifikasi tentang check-in, peringkat, badge, dan pengumuman.',
    'Kami tidak menjual datamu dan tidak menampilkan iklan.',
  ];

  static const privacyPublicHeading = 'Yang terlihat orang lain';
  static const privacyPublicBody =
      'Username, poin, dan peringkatmu tampil di papan peringkat. '
      'Ulasanmu tampil di halaman tempat bersama username-mu. '
      'Email, posisi check-in, dan riwayat check-inmu tidak ditampilkan ke pengguna lain.';

  static const privacyThirdHeading = 'Pihak ketiga';
  static const privacyThirdBullets = [
    'Gambar peta diambil dari penyedia peta (lihat halaman Kredit). Penyedia peta bisa melihat alamat IP dan area peta yang kamu buka.',
    'Untuk menghitung rute, titik awal dan tujuan dikirim lewat server kami ke OpenRouteService.',
    'Notifikasi push diantar oleh Firebase Cloud Messaging (Google) memakai token perangkatmu.',
    'Email berisi kode verifikasi dikirim lewat Gmail (Google), sehingga Google memproses alamat emailmu dan isi pesan itu.',
    'Tombol "Buka di Google Maps" membuka aplikasi lain di ponselmu. Data yang kamu bagikan di sana tunduk pada kebijakan aplikasi itu.',
  ];

  static const privacyKeepHeading = 'Berapa lama data disimpan';
  static const privacyKeepBullets = [
    'Akun, check-in, ulasan, poin, dan badge disimpan sampai kamu menghapus akunmu.',
    'Posisi check-in yang lebih dari 90 hari dibulatkan sehingga hanya menunjukkan area kira-kira 1 km.',
    'Notifikasi yang sudah dibaca dihapus setelah 90 hari.',
    'Token perangkat yang tidak aktif selama 60 hari dihapus.',
    'Data pendaftaran yang belum dikonfirmasi dengan kode dari email dihapus setelah 24 jam. Akun baru dibuat setelah kodenya benar.',
  ];

  static const privacyRightsHeading = 'Kendalimu';
  static const privacyRightsBullets = [
    'Ubah nama dan username di Profil, tab Edit profil.',
    'Ubah password di Profil, tab Keamanan. Jika lupa, pakai "Lupa password?" di halaman masuk.',
    'Hapus akun di Profil, tab Keamanan. Akunmu dan seluruh datanya dihapus permanen dan tidak bisa dikembalikan.',
  ];

  static const privacySecurityHeading = 'Keamanan';
  static const privacySecurityBody =
      'Data dikirim lewat koneksi terenkripsi (HTTPS). Akses ke panel admin dibatasi, dan tindakan admin dicatat.';

  static const privacyChangesHeading = 'Perubahan kebijakan';
  static const privacyChangesBody =
      'Jika kebijakan ini berubah, tanggal di atas ikut diperbarui dan perubahan penting diumumkan lewat aplikasi.';

  static const privacyContactHeading = 'Pertanyaan';
  static const privacyContactBody = 'Ada pertanyaan tentang datamu? Hubungi kami di';
}
