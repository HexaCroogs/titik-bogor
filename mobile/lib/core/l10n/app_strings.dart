/// Indonesian UI copy, following the design prototype.
abstract final class AppStrings {
  static const appName = 'TitikBogor';
  static const tagline = 'Mau ngopi? Langsung gas check-in aja!';

  // Validation
  static const fieldRequired = 'Wajib diisi';
  static const passwordTooShort = 'Minimal 8 karakter';

  // Splash
  static const tryAgain = 'Coba lagi';
  static const genericError = 'Terjadi kesalahan. Silakan coba lagi.';

  // Login
  static const loginEyebrow = 'Peta ngopi kota Bogor';
  static const loginTitle = 'Masuk ke akunmu';
  static const email = 'Email';
  static const password = 'Password';
  static const loginButton = 'Masuk';
  static const noAccount = 'Belum punya akun?';
  static const registerLink = 'Daftar';
  static const forgotLink = 'Lupa password?';

  // Register
  static const registerTitle = 'Buat akun';
  static const fullName = 'Nama lengkap';
  static const fullNameHint = 'Muhammad Fauzan';
  static const username = 'Username';
  static const usernameHint = 'fauzan_ngopi';
  static const usernameHelper = 'Huruf kecil, angka, dan garis bawah, 3-20 karakter';
  static const emailHint = 'kamu@email.com';
  static const passwordHint = 'Minimal 8 karakter';
  static const passwordHelper = 'Gunakan kombinasi huruf dan angka';
  static const registerButton = 'Daftar dan mulai';
  static const back = 'Kembali';

  // Onboarding
  static const next = 'Lanjut';
  static const start = 'Mulai';
  static const skip = 'Lewati';
  static const onb1Label = 'Jelajah';
  static const onb1Title = 'Temukan titik ngopi';
  static const onb1Body = 'Lihat kafe, warkop, dan warmindo terdekat di peta Bogor.';
  static const onb2Label = 'Check-in';
  static const onb2Title = 'Buktikan dengan check-in';
  static const onb2Body = 'Datang ke tempatnya, lalu check-in dalam radius 100 m untuk dapat poin.';
  static const onb3Label = 'Peringkat';
  static const onb3Title = 'Kumpulkan poin dan badge';
  static const onb3Body = 'Naik peringkat dan buka badge dari setiap tempat yang kamu kunjungi.';

  // Home (older placeholder strings, kept for now)
  static String homeGreeting(String name) => 'Halo, $name';
  static String homePoints(int points) => '$points poin';
  static const homeComingSoon = 'Peta dan daftar tempat segera hadir.';

  // Navigation
  static const navExplore = 'Jelajah';
  static const navLeaderboard = 'Peringkat';
  static const navBadges = 'Badge';

  // Explore
  static const exploreTitle = 'Jelajah Bogor';
  static String exploreCount(int count) => '$count titik ngopi ditemukan';
  static const searchHint = '\u{1F50D}  Cari nama tempat atau alamat\u2026';
  static const all = 'Semua';
  static const viewList = 'Daftar';
  static const viewMap = 'Peta';
  static const mapSoon = 'Tampilan peta hadir di langkah berikutnya.';
  static const myLocation = 'Lokasiku';
  static const showAllResults = 'Tampilkan semua hasil';
  static const emptyTitle = 'Tempat tidak ditemukan';
  static const emptyBody = 'Coba kata kunci lain atau perluas jarak pencarian.';
  static const loadError = 'Gagal memuat tempat.';
  static const noReviews = 'Belum ada ulasan';

  // Leaderboard
  static const leaderboardEyebrow = 'Gamifikasi';
  static const leaderboardTitle = 'Leaderboard';
  static const leaderboardSubtitle = 'Pengunjung paling rajin ngopi di Bogor.';
  static const leaderboardEmpty = 'Belum ada yang masuk peringkat. Jadilah yang pertama check-in!';
  static const yourPosition = 'Posisi kamu';
  static String ranksToTop(int count, int size) => '$count peringkat lagi ke Top $size';
  static String inTop(int size) => 'Kamu masuk Top $size!';
  static const notRankedYet = 'Belum masuk peringkat. Check-in untuk mendapat poin pertamamu.';
  static const leaderboardLoadError = 'Gagal memuat peringkat.';

  // Badges
  static const badgesEyebrow = 'Koleksi badge';
  static const badgesTitle = 'Pencapaianmu';
  static String badgesCollected(int earned, int total) => '$earned/$total badge terkumpul';
  static const badgesLoadError = 'Gagal memuat badge.';
  static const earnedChip = 'Diperoleh';
  static const lockedChip = 'Belum diperoleh';
  static String earnedOn(String date) => 'Diperoleh pada $date';
  static String badgeProgress(int current, int target) => '$current / $target';
  static const close = 'Tutup';

  // Cafe detail
  static const detailTitle = 'Detail tempat';
  static const openingHours = 'Jam buka';
  static const fromYou = 'dari lokasimu';
  static String reviewCount(int count) => '$count ulasan';
  static const reviewsTitle = 'Ulasan';
  static const directions = 'Petunjuk arah';
  static const googleMaps = 'Google Maps';
  static const openInGoogleMaps = 'Buka di Google Maps';
  static const call = 'Telepon';
  static const website = 'Situs web';
  static const cannotOpen = 'Tidak bisa membuka aplikasi untuk ini.';

  // Notifications
  static const notificationsTitle = 'Notifikasi';
  static String notificationsUnread(int count) => '$count notifikasi belum dibaca';
  static String unreadCount(int count) => '$count belum dibaca';
  static const allRead = 'Semua sudah dibaca';
  static const markAllRead = 'Tandai semua dibaca';
  static const notificationsEmptyTitle = 'Belum ada notifikasi';
  static const notificationsEmptyBody =
      'Check-in, naik peringkat, dan badge baru akan muncul di sini.';
  static const notificationsLoadError = 'Gagal memuat notifikasi.';

  // Rating filter
  static const minRating = 'Rating minimal';
  static String ratingAtLeast(double rating) {
    final text = rating == rating.roundToDouble()
        ? rating.toStringAsFixed(0)
        : rating.toStringAsFixed(1).replaceAll('.', ',');

    return '\u2605 $text+';
  }

  static const ratingFilterNote = 'Tempat yang belum punya ulasan tidak ikut ditampilkan.';
  static const emptyRatingTitle = 'Belum ada tempat dengan rating ini';
  static const emptyRatingBody =
      'Ulasan baru mulai terkumpul. Coba rating yang lebih rendah, atau jadilah yang pertama mengulas.';
  static const clearRatingFilter = 'Hapus filter rating';

  // Reviews
  static const reviewsEmptyFirst = 'Jadilah yang pertama mengulas tempat ini.';
  static const reviewsEmptyOthers = 'Belum ada yang mengulas tempat ini.';
  static const reviewNeedsCheckIn = 'Check-in di sini untuk bisa menulis ulasan.';
  static const reviewsLoadError = 'Gagal memuat ulasan.';
  static const writeReview = 'Tulis ulasan';
  static const editReview = 'Ubah ulasan';
  static const edit = 'Ubah';
  static const yourReview = 'Ulasanmu';
  static String starCount(int count) => '$count bintang';
  static String ratingLabel(int rating) => switch (rating) {
        1 => 'Mengecewakan',
        2 => 'Kurang',
        3 => 'Lumayan',
        4 => 'Bagus',
        _ => 'Luar biasa',
      };
  static const ratingHint = 'Ketuk bintang untuk memberi nilai';
  static const reviewCommentHint = 'Ceritakan pengalamanmu (opsional)';
  static const reviewSubmit = 'Kirim ulasan';
  static const reviewRatingRequired = 'Pilih jumlah bintang dulu.';
  static const reviewCommentTooLong = 'Ulasan terlalu panjang. Maksimal 500 karakter.';
  static const reviewNeedsCheckInError = 'Check-in dulu di tempat ini sebelum menulis ulasan.';
  static const reviewAlreadyExists = 'Kamu sudah mengulas tempat ini.';
  static const reviewSaveError = 'Ulasan belum tersimpan. Coba lagi.';
  static const reviewDeleteError = 'Ulasan belum terhapus. Coba lagi.';
  static const reviewSaved = 'Ulasan tersimpan';
  static const reviewUpdated = 'Ulasan diperbarui';
  static const reviewDeleted = 'Ulasan dihapus';
  static const deleteReview = 'Hapus ulasan';
  static const deleteReviewBody =
      'Hapus ulasanmu? Penilaian tempat ini dihitung ulang tanpa ulasanmu.';
  static const deleteReviewConfirm = 'Ya, hapus';
  static String reviewPromptTitle(String cafe) => 'Bagaimana kesanmu di $cafe?';
  static const reviewPromptBody = 'Ketuk bintang untuk menulis ulasan.';

  // Check-in on the detail screen
  static const checkInHere = 'Check in di sini';
  static const checkedInToday = 'Sudah check-in hari ini';
  static const checkInPointsLabel = 'poin check-in';
  static String checkInPoints(int points) => '+$points';
  static String checkInHint(String distance, int radius) =>
      'Kamu $distance dari sini. Check-in hanya bisa dalam radius $radius m.';

  // Check-in flow
  static const verifying = 'Memverifikasi';
  static const verifyingTitle = 'Memverifikasi lokasi\u2026';
  static const verifyingBody = 'Jangan tutup aplikasi sebentar.';
  static const checkInSuccessLabel = 'Check-in berhasil';
  static String checkInSuccessTitle(int points) => '+$points poin';
  static String checkInSuccessBody(String cafe, int total) =>
      'Kamu check-in di $cafe. Total poinmu sekarang $total.';
  static String newBadge(String name) => 'Badge baru: $name';
  static const yourRank = 'Peringkat kamu';
  static const seeBadges = 'Lihat badge';
  static const checkInFailedLabel = 'Check-in gagal';
  static const tooFarTitle = 'Kamu terlalu jauh';
  static String tooFarBody(String cafe, String distance, int radius) =>
      'Kamu $distance dari $cafe. Check-in hanya bisa dalam radius $radius m.';
  static const tooFarBodyUnknown = 'Check-in hanya bisa dilakukan di dekat tempat ini.';
  static const alreadyTitle = 'Sudah check-in hari ini';
  static String alreadyBody(String cafe) => 'Kamu bisa check-in lagi di $cafe besok.';
  static const staleTitle = 'Lokasimu sudah kedaluwarsa';
  static const staleBody = 'Pembacaan lokasi terlalu lama. Coba lagi.';
  static const weakGpsTitle = 'Sinyal GPS lemah';
  static const weakGpsBody = 'Pindah ke area terbuka, lalu coba lagi.';
  static const mockTitle = 'Lokasi palsu terdeteksi';
  static const mockBody = 'Matikan lokasi palsu untuk check-in.';
  static const noLocationTitle = 'Lokasimu tidak ditemukan';
  static const noPermissionBody = 'Izinkan akses lokasi untuk check-in.';
  static const blockedBody = 'Aktifkan izin lokasi untuk aplikasi ini lewat pengaturan.';
  static const locationOffBody = 'Nyalakan lokasi di ponselmu untuk check-in.';
  static const timeoutBody = 'Lokasi belum ketemu. Coba lagi di tempat yang lebih terbuka.';
  static const notFoundTitle = 'Tempat tidak tersedia';
  static const notFoundBody = 'Tempat ini sudah tidak tersedia untuk check-in.';
  static const rateLimitTitle = 'Terlalu banyak percobaan';
  static const rateLimitBody = 'Tunggu sebentar, lalu coba lagi.';
  static const offlineTitle = 'Tidak bisa terhubung';
  static const offlineBody = 'Periksa koneksi internetmu, lalu coba lagi.';
  static const checkInErrorTitle = 'Terjadi kesalahan';
  static const checkInErrorBody = 'Check-in belum berhasil. Coba lagi.';
  static const emailNotVerifiedTitle = 'Verifikasi email dulu';
  static const emailNotVerifiedBody =
      'Check-in baru bisa dipakai setelah emailmu terverifikasi. Masukkan kode 6 digit dari emailmu.';
  static const emailNotVerifiedError = 'Verifikasi emailmu dulu sebelum menulis ulasan.';
  static const verifyEmailButton = 'Verifikasi email';
  static const backToPlace = 'Kembali';
  static const findOtherPlace = 'Cari tempat lain';

  // Route
  static const routeTitle = 'Rute';
  static const modeWalking = 'Jalan kaki';
  static const modeDriving = 'Berkendara';
  static const routeNeedsLocation = 'Aktifkan lokasi untuk melihat rute dari posisimu.';
  static const routeTooFar = 'Terlalu jauh untuk berjalan kaki. Coba rute berkendara.';
  static const routeNotFound = 'Rute ke tempat ini tidak ditemukan.';
  static const routeUnavailable =
      'Layanan rute sedang tidak tersedia. Coba lagi nanti, atau buka di Google Maps.';
  static const switchToDriving = 'Lihat rute berkendara';
  static const stopNavigation = 'Selesai';
  static const arrived = 'Kamu sudah sampai';
  static const rerouting = 'Mencari rute baru\u2026';
  static const offRoute = 'Kamu keluar dari rute';

  // Location prompt
  static const locationPrompt =
      'Izinkan lokasi untuk melihat jarak ke tiap tempat dan mengurutkan dari yang terdekat.';
  static const locationDenied =
      'Izin lokasi belum diberikan. Izinkan untuk melihat jarak ke tiap tempat.';
  static const locationBlocked =
      'Izin lokasi dimatikan untuk aplikasi ini. Aktifkan lewat pengaturan untuk melihat jarak.';
  static const locationOff = 'Layanan lokasi di ponselmu mati. Nyalakan untuk melihat jarak.';
  static const locationFailed = 'Lokasimu belum ditemukan. Coba lagi.';
  static const allowLocation = 'Izinkan lokasi';
  static const later = 'Nanti';
  static const openSettings = 'Buka pengaturan';
  static const turnOnLocation = 'Nyalakan lokasi';

  // Filter sheet
  static const filterTitle = 'Filter';
  static const maxDistance = 'Jarak maksimal';
  static const distanceNeedsLocation = 'Aktifkan lokasi untuk memfilter jarak.';
  static const reset = 'Reset';
  static const apply = 'Terapkan';

  // Profile
  static const profileTitle = 'Profil';
  static const joined = 'Bergabung';
  static const statPoints = 'Total poin';
  static const statRank = 'Peringkat';
  static const statCheckins = 'Check-in';
  static const statBadges = 'Badge';
  static const tabHistory = 'Histori';
  static const tabEdit = 'Edit profil';
  static const tabSecurity = 'Keamanan';
  static const historyEmpty =
      'Belum ada check-in. Kunjungi sebuah tempat dan check-in untuk mendapat poin.';
  static const loadMore = 'Muat lebih banyak';
  static const save = 'Simpan perubahan';
  static const logout = 'Keluar';
  static const profileSaved = 'Profil disimpan';
  static const currentPassword = 'Password saat ini';
  static const newPassword = 'Password baru';
  static const changePassword = 'Ubah password';
  static const passwordChanged = 'Password diubah. Perangkat lain telah dikeluarkan.';
  static const deleteAccount = 'Hapus akun';
  static const deleteTitle = 'Hapus akun?';
  static const deleteBody =
      'Akunmu dan seluruh datanya dihapus permanen dan tidak bisa dikembalikan. '
      'Masukkan password untuk konfirmasi.';
  static const cancel = 'Batal';

  // Email code (verify email, forgot password)
  static const codeLabel = 'Kode 6 digit';
  static const codeHint = '123456';
  static const codeInvalid = 'Kode terdiri dari 6 digit';
  static const resendCode = 'Kirim ulang kode';
  static String resendIn(int seconds) => 'Kirim ulang kode ($seconds dtk)';
  static const codeResent = 'Kode baru sudah dikirim. Cek emailmu.';

  static const verifyTitle = 'Verifikasi email';
  static String verifyBody(String email) =>
      'Kami mengirim kode 6 digit ke $email. Masukkan kode itu di bawah. Cek juga folder spam.';
  static const verifyButton = 'Verifikasi';
  static const registerCodeTitle = 'Konfirmasi email';
  static String registerCodeBody(String email) =>
      'Kami mengirim kode 6 digit ke $email. Akunmu dibuat setelah kodenya benar. Cek juga folder spam.';
  static const registerCodeButton = 'Buat akun';
  static const registerCodeWrongEmail = 'Salah alamat email? Kembali, ubah emailnya, lalu daftar lagi.';
  static const accountCreated = 'Akun dibuat. Selamat datang!';
  static const verifyLogout = 'Keluar';
  static const verifyWrongEmail = 'Salah alamat email? Keluar, lalu daftar lagi dengan email yang benar.';
  static const verifyDone = 'Email terverifikasi';

  static const forgotTitle = 'Lupa password';
  static const forgotBody =
      'Masukkan email akunmu. Kami kirim kode 6 digit untuk membuat password baru.';
  static const forgotButton = 'Kirim kode';
  static const resetTitle = 'Password baru';
  static const resetBody =
      'Jika emailnya terdaftar, kode 6 digit sudah dikirim. Masukkan kode itu dan password barumu.';
  static const resetButton = 'Simpan password';
  static const passwordReset = 'Password diubah. Silakan masuk dengan password barumu.';
}
