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

  // Home
  static String homeGreeting(String name) => 'Halo, $name';
  static String homePoints(int points) => '$points poin';
  static const homeComingSoon = 'Peta dan daftar tempat segera hadir.';

  // Profile
  static const profileTitle = 'Profil';
  static const joined = 'Bergabung';
  static const statPoints = 'Total poin';
  static const statCheckins = 'Check-in';
  static const tabEdit = 'Edit profil';
  static const tabSecurity = 'Keamanan';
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
}
