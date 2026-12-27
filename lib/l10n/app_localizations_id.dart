// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appName => 'Slera';

  @override
  String get motto => 'Dapurmu. Caramu.';

  @override
  String get home => 'Beranda';

  @override
  String get kitchen => 'Dapur';

  @override
  String get activity => 'Aktivitas';

  @override
  String get chat => 'Obrolan';

  @override
  String get profile => 'Profil';

  @override
  String get discovery => 'Jelajahi';

  @override
  String get social => 'Sosial';

  @override
  String get recipes => 'Resep';

  @override
  String get pantry => 'Stok Dapur';

  @override
  String get shopping => 'Belanja';

  @override
  String get cooking => 'Masak';

  @override
  String get personalization => 'Personalisasi';

  @override
  String get getStarted => 'Mulai';

  @override
  String get createANewAccount => 'Bergabung dengan komunitas pecinta kuliner kami.';

  @override
  String get logInToYourAccount => 'Selamat datang kembali! Yuk, mulai masak.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Kata sandi';

  @override
  String get login => 'Masuk';

  @override
  String get createAccount => 'Buat Akun';

  @override
  String get orContinueWith => 'atau lanjutkan dengan';

  @override
  String get alreadyHaveAnAccount => 'Sudah punya akun? Masuk';

  @override
  String get dontHaveAnAccount => 'Belum punya akun? Daftar sekarang';

  @override
  String get errorInvalidEmail => 'Format email tidak valid.';

  @override
  String get errorWrongPassword => 'Kata sandi yang kamu masukkan salah.';

  @override
  String get errorUserNotFound => 'Akun dengan email atau username ini tidak ditemukan.';

  @override
  String get errorEmailAlreadyUsed => 'Email ini sudah terdaftar.';

  @override
  String get errorWeakPassword => 'Kata sandi minimal harus 6 karakter.';

  @override
  String get errorNetwork => 'Gagal terhubung. Periksa koneksi internetmu.';

  @override
  String get errorCancelled => 'Masuk dibatalkan.';

  @override
  String get errorPopupClosed => 'Jendela masuk ditutup.';

  @override
  String get errorUnknown => 'Terjadi kesalahan. Silakan coba lagi.';

  @override
  String get errorEmailEmpty => 'Masukkan emailmu.';

  @override
  String get errorPasswordEmpty => 'Masukkan kata sandimu.';

  @override
  String get errorInvalidCredential => 'Email atau kata sandi yang kamu masukkan salah.';

  @override
  String get errorRequiresRecentLogin => 'Operasi ini sensitif dan memerlukan autentikasi terbaru. Silakan masuk kembali untuk menghapus akun Anda.';

  @override
  String get recipeTitle => 'Judul Resep';

  @override
  String get recipeTitleHint => 'cth. Pasta Rahasia Nenek';

  @override
  String get recipe => 'Resep';

  @override
  String get createRecipe => 'Buat Resep';

  @override
  String get editRecipe => 'Edit resep';

  @override
  String get deleteRecipe => 'Hapus resep';

  @override
  String get deleteRecipeConfirmation => 'Yakin ingin menghapus resep ini?';

  @override
  String get delete => 'Hapus';

  @override
  String get recipeDeleted => 'Resep dihapus';

  @override
  String inspiredBy(String recipeTitle) {
    return 'Terinspirasi oleh $recipeTitle';
  }

  @override
  String get openRecipeDetail => 'Lihat detail resep';

  @override
  String get recipeId => 'ID Resep';

  @override
  String get description => 'Deskripsi';

  @override
  String get descriptionHint => 'Cerita singkat atau tips tentang masakan ini...';

  @override
  String get servings => 'Porsi';

  @override
  String get ingredients => 'Bahan-bahan';

  @override
  String get ingredientName => 'Nama bahan';

  @override
  String get ingredientNameHint => 'cth. Dada ayam';

  @override
  String get quantity => 'Jumlah';

  @override
  String get unit => 'Satuan';

  @override
  String get unitGram => 'g';

  @override
  String get unitKilogram => 'kg';

  @override
  String get unitMilliliter => 'ml';

  @override
  String get unitLiter => 'l';

  @override
  String get unitPiece => 'pcs';

  @override
  String get unitTablespoon => 'sdm';

  @override
  String get unitTeaspoon => 'sdt';

  @override
  String get unitCup => 'gelas';

  @override
  String get unitPound => 'lb';

  @override
  String get unitOunce => 'ons';

  @override
  String get unitOns => 'ons';

  @override
  String get unitPint => 'pt';

  @override
  String get unitQuart => 'qt';

  @override
  String get unitGallon => 'gal';

  @override
  String get unitPinch => 'cubit';

  @override
  String get unitDash => 'sedikit';

  @override
  String get unitHandful => 'genggam';

  @override
  String get unitClove => 'siung';

  @override
  String get unitBunch => 'ikat';

  @override
  String get unitPack => 'bungkus';

  @override
  String get unitCan => 'kaleng';

  @override
  String get unitJar => 'jar';

  @override
  String get unitBottle => 'botol';

  @override
  String get unitSlice => 'potong';

  @override
  String get unitButir => 'butir';

  @override
  String get unitSiung => 'siung';

  @override
  String get unitIkat => 'ikat';

  @override
  String get unitBungkus => 'bungkus';

  @override
  String get unitPotong => 'potong';

  @override
  String get unitKaleng => 'kaleng';

  @override
  String get unitBotol => 'botol';

  @override
  String get unitCubit => 'cubit';

  @override
  String get unitGenggam => 'genggam';

  @override
  String get steps => 'Langkah-langkah';

  @override
  String get instruction => 'Instruksi';

  @override
  String get durationSeconds => 'Durasi (detik)';

  @override
  String get secondsShort => 'dtk';

  @override
  String get addIngredient => 'Tambah bahan';

  @override
  String get addStep => 'Tambah langkah';

  @override
  String get saveRecipe => 'Simpan resep';

  @override
  String get cancel => 'Batal';

  @override
  String get remove => 'Hapus';

  @override
  String get removeIngredient => 'Hapus bahan';

  @override
  String get removeStep => 'Hapus langkah';

  @override
  String batchReviewItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count item siap ditinjau',
      one: '1 item siap ditinjau',
      zero: 'Belum ada item untuk ditinjau',
    );
    return '$_temp0';
  }

  @override
  String get batchReviewAddAction => 'Tambah';

  @override
  String get batchReviewRemoveAction => 'Hapus';

  @override
  String get batchReviewReady => 'Siap';

  @override
  String get batchReviewNeedsReview => 'Perlu cek';

  @override
  String get batchReviewSourceVoice => 'Suara';

  @override
  String get noIngredients => 'Belum ada bahan';

  @override
  String get noSteps => 'Belum ada langkah';

  @override
  String get notAuthenticated => 'Belum masuk';

  @override
  String get recipeSaved => 'Resep disimpan';

  @override
  String get recipeUpdated => 'Resep diperbarui';

  @override
  String get editIngredient => 'Edit bahan';

  @override
  String get editStep => 'Edit langkah';

  @override
  String get saveIngredient => 'Simpan bahan';

  @override
  String get saveStep => 'Simpan langkah';

  @override
  String get menu => 'Menu';

  @override
  String get logout => 'Keluar';

  @override
  String get settings => 'Pengaturan';

  @override
  String get accountSettingsTitle => 'Akun';

  @override
  String get preferencesSettingsTitle => 'Preferensi';

  @override
  String get privacySafetySettingsTitle => 'Privasi & keamanan';

  @override
  String get billingPlansSettingsTitle => 'Tagihan & paket';

  @override
  String get settingsSharedKitchen => 'Dapur bersama';

  @override
  String get settingsEmailVerified => 'Email terverifikasi';

  @override
  String get settingsNotificationSubtitle => 'Kotak masuk, jumlah belum dibaca, dan tindakan notifikasi';

  @override
  String get settingsPrivacySubtitle => 'Pengguna diblokir, laporan, dan batas data';

  @override
  String get settingsBillingSubtitle => 'Status paket dan penyedia tagihan';

  @override
  String get blockedUsers => 'Pengguna diblokir';

  @override
  String get blockedUsersSubtitle => 'Akun yang diblokir disembunyikan dari permukaan komunitas.';

  @override
  String blockedUsersCount(Object count) {
    return '$count diblokir';
  }

  @override
  String get reports => 'Laporan';

  @override
  String get reportsSubtitle => 'Laporan yang kamu kirim disimpan untuk tinjauan moderasi.';

  @override
  String get privacyPolicy => 'Kebijakan Privasi';

  @override
  String get privacyPolicySubtitle => 'Lihat cara Slera mengelola profil publik dan data dapur pribadimu.';

  @override
  String get privacyRulesSummary => 'Profil publik, data dapur pribadi, dan data rumah tanggamu memakai aturan akses terpisah.';

  @override
  String get notificationSettingsSubtitle => 'Buka kotak masuk notifikasi dan tindakan notifikasi.';

  @override
  String get notificationSettingsFutureControls => 'Sakelar preferensi push perangkat belum tersambung; tindakan kotak masuk di atas sudah aktif.';

  @override
  String notificationActivityUnread(Object count) {
    return '$count aktivitas belum dibaca';
  }

  @override
  String notificationChatUnread(Object count) {
    return '$count chat belum dibaca';
  }

  @override
  String get notificationOpenInbox => 'Buka kotak masuk notifikasi';

  @override
  String get notificationMarkActivityRead => 'Tandai aktivitas sudah dibaca';

  @override
  String get notificationMarkChatRead => 'Tandai chat sudah dibaca';

  @override
  String get notificationClearActivity => 'Hapus notifikasi aktivitas';

  @override
  String get billingPlanStatus => 'Status paket';

  @override
  String get billingCurrentPlan => 'Paket saat ini';

  @override
  String get billingPlanComparison => 'Perbandingan paket';

  @override
  String get billingPlanIncluded => 'Termasuk saat ini';

  @override
  String get billingFreePromise => 'Free menjaga loop dapur inti tetap bisa dipakai.';

  @override
  String get billingPlusPromise => 'Plus membuka fitur AI harian dengan kuota lebih tinggi untuk masak sendiri atau berdua.';

  @override
  String get billingProPromise => 'Pro membuka kapasitas AI maksimal untuk rumah tangga yang berkoordinasi bersama.';

  @override
  String get settingsDataBoundaries => 'Batas data';

  @override
  String get settingsPublicProfileBoundary => 'Profil publik: username, nama tampilan, avatar, bio, resep publik, dan jumlah sosial.';

  @override
  String get settingsPrivateKitchenBoundary => 'Dapur pribadi: stok dapur, belanja, struk, memasak, dan preferensi.';

  @override
  String get settingsHouseholdBoundary => 'Data rumah tangga: stok bersama, belanja, rencana, akses anggota, dan Sparks bersama.';

  @override
  String get settingsOpenAccountControls => 'Buka kontrol akun';

  @override
  String get settingsOpenPublicProfile => 'Buka profil publik';

  @override
  String get language => 'Bahasa';

  @override
  String get theme => 'Tema';

  @override
  String get systemTheme => 'Sistem';

  @override
  String get lightTheme => 'Terang';

  @override
  String get darkTheme => 'Gelap';

  @override
  String get english => 'Inggris';

  @override
  String get indonesian => 'Indonesia';

  @override
  String get searchLoadedRecipes => 'Jelajahi berbagai cita rasa dengan mencari resep.';

  @override
  String get noRecipesFound => 'Tidak ada resep yang cocok dengan pencarianmu.';

  @override
  String get tryAnotherSearchOrAddRecipe => 'Coba kata kunci lain atau buat resepmu sendiri untuk dibagikan!';

  @override
  String get couldNotLoadRecipes => 'Resep tidak bisa dimuat saat ini.';

  @override
  String get couldNotLoadYourRecipes => 'Resepmu tidak bisa dimuat';

  @override
  String get tryAgain => 'Coba lagi';

  @override
  String get loadTenMore => 'Muat 10 lagi';

  @override
  String get pullUpToLoadTenMore => 'Tarik ke atas untuk muat 10 lagi';

  @override
  String get allCaughtUp => 'Kamu sudah melihat semua yang terbaru!';

  @override
  String get yourRecipesWillAppearHere => 'Mahakarya kulinermu akan tampil di sini.';

  @override
  String get profileNoRecipesYetTitle => 'Siap berbagi resep pertamamu?';

  @override
  String get profileNoRecipesYetBody => 'Kamu belum punya resep. Yuk mulai dengan mengunggah kreasi pertamamu!';

  @override
  String get loadingRecipes => 'Memuat resep';

  @override
  String get servingCountOne => '1 porsi';

  @override
  String servingCountOther(Object count) {
    return '$count porsi';
  }

  @override
  String get itemCountOne => '1 item';

  @override
  String itemCountOther(Object count) {
    return '$count item';
  }

  @override
  String get ingredientCountOne => '1 bahan';

  @override
  String ingredientCountOther(Object count) {
    return '$count bahan';
  }

  @override
  String get secondCountOne => '1 dtk';

  @override
  String secondCountOther(Object count) {
    return '$count dtk';
  }

  @override
  String get minuteCountOne => '1 mnt';

  @override
  String minuteCountOther(Object count) {
    return '$count mnt';
  }

  @override
  String get hourCountOne => '1 jam';

  @override
  String hourCountOther(Object count) {
    return '$count jam';
  }

  @override
  String get dayCountOne => '1 hari';

  @override
  String dayCountOther(Object count) {
    return '$count hari';
  }

  @override
  String get edit => 'Edit';

  @override
  String get searchForRecipe => 'Cari resep';

  @override
  String get errorEmptyTitle => 'Kasih judul yang menarik untuk resepmu!';

  @override
  String get errorEmptyIngredientName => 'Apa nama bahan ini?';

  @override
  String get errorInvalidQuantity => 'Masukkan jumlah yang valid.';

  @override
  String get errorEmptyInstruction => 'Jangan lupa isi instruksi untuk langkah ini!';

  @override
  String get errorInvalidDuration => 'Berapa lama langkah ini?';

  @override
  String get errorEmptyIngredients => 'Resepmu butuh minimal satu bahan.';

  @override
  String get errorEmptySteps => 'Resepmu butuh minimal satu langkah.';

  @override
  String get loading => 'Memuat...';

  @override
  String get errorSomethingWentWrong => 'Terjadi kesalahan';

  @override
  String get username => 'Username';

  @override
  String get claimUsernameTitle => 'Pilih username Slera kamu';

  @override
  String get claimUsernameSubtitle => 'Ini nama yang dipakai pengguna lain untuk menemukan dan mengenalimu.';

  @override
  String get displayName => 'Nama tampilan';

  @override
  String get confirmPassword => 'Konfirmasi kata sandi';

  @override
  String get errorPasswordMismatch => 'Kata sandi tidak cocok.';

  @override
  String get errorUsernameMinLength => 'Username minimal 3 karakter.';

  @override
  String get errorUsernameAlreadyUsed => 'Username ini sudah dipakai.';

  @override
  String get searchTitle => 'Cari';

  @override
  String get searchPeopleAndRecipes => 'Temukan foodie dan resep yang lagi tren.';

  @override
  String get tabAccounts => 'Kreator';

  @override
  String get tabRecipes => 'Resep';

  @override
  String get follow => 'Ikuti';

  @override
  String get following => 'Diikuti';

  @override
  String get statRecipes => 'Resep';

  @override
  String get statFollowers => 'Pengikut';

  @override
  String get followerCountOne => '1 pengikut';

  @override
  String followerCountOther(Object count) {
    return '$count pengikut';
  }

  @override
  String get statFollowing => 'Mengikuti';

  @override
  String get editProfile => 'Edit profil';

  @override
  String get save => 'Simpan';

  @override
  String get profileUpdated => 'Profil diperbarui';

  @override
  String get featureComingSoon => 'Segera hadir';

  @override
  String get loadingApp => 'Memuat';

  @override
  String get brandGoogle => 'Google';

  @override
  String get brandApple => 'Apple';

  @override
  String get noSearchResults => 'Kreator tidak ditemukan.';

  @override
  String get publicProfileNoRecipes => 'Kreator ini belum punya resep.';

  @override
  String get publicProfileNoRecipesDetail => 'Ikuti mereka agar kamu tahu saat mereka posting resep pertamanya!';

  @override
  String get searchCreatorsEngage => 'Temukan kreator baru dan sesama pecinta kuliner.';

  @override
  String get searchRecipesEngage => 'Cari inspirasi makan berikutnya atau jelajahi cita rasa yang lagi hits.';

  @override
  String get searchPermissionDenied => 'Kamu tidak punya izin untuk memuat hasil ini. Masuk ulang lalu coba lagi.';

  @override
  String get searchOfflineMessage => 'Sepertinya kamu sedang offline. Periksa koneksi lalu coba lagi.';

  @override
  String get searchIndexPreparing => 'Indeks pencarian sedang disiapkan. Coba lagi sebentar lagi.';

  @override
  String get searchPartialFailureTitle => 'Sebagian hasil gagal dimuat';

  @override
  String get searchPartialFailureMessage => 'Hasil yang sudah tampil tetap bisa dibuka. Coba lagi untuk lanjut memuat.';

  @override
  String get addMissingToShoppingTooltip => 'Tambah bahan yang kurang ke daftar belanja';

  @override
  String get shoppingRecipeAlreadyCovered => 'Mantap, stok dapur dan daftar belanjamu sudah cukup untuk resep ini.';

  @override
  String shoppingRecipeIngredientsAdded(int count) {
    return '$count bahan yang kurang ditambahkan ke daftar belanjamu.';
  }

  @override
  String shoppingAddMissingIngredientsPrompt(int count) {
    return 'Tambahkan $count bahan yang kurang ke daftar belanjamu.';
  }

  @override
  String shoppingRecipeCoverage(Object quantity) {
    return 'Mencukupi $quantity';
  }

  @override
  String shoppingBoughtAddedToPantry(Object name) {
    return '$name sudah masuk ke stok dapurmu.';
  }

  @override
  String get shoppingQuickAddTitle => 'Tambah cepat';

  @override
  String get shoppingItemHint => 'Bahan';

  @override
  String get shoppingQuantityHint => 'Jml';

  @override
  String get shoppingAddItem => 'Tambah item';

  @override
  String get shoppingEmptyTitle => 'Mulai belanja';

  @override
  String get shoppingEmptyMessage => 'Susun daftar dari bahan resep, tambah item manual, atau biarkan Slera menyarankan kebutuhan dapur berikutnya.';

  @override
  String get shoppingAddEssentials => 'Sarankan restock';

  @override
  String get shoppingToBuy => 'Perlu dibeli';

  @override
  String get shoppingDone => 'Selesai';

  @override
  String shoppingRemainingCount(Object count) {
    return '$count item lagi';
  }

  @override
  String get shoppingStatusToBuy => 'Perlu dibeli';

  @override
  String get shoppingStatusBought => 'Sudah dibeli';

  @override
  String get shoppingPutAwayBought => 'Simpan ke stok';

  @override
  String get shoppingPutAwayHint => 'Barang yang sudah dibeli baru masuk ke stok dapurmu setelah disimpan.';

  @override
  String shoppingBoughtClearedToPantry(Object count) {
    return '$count item dipindah ke stok dapur.';
  }

  @override
  String shoppingBoughtPartiallyClearedToPantry(Object kept, Object moved) {
    return '$moved item dipindah ke stok dapur. $kept item tetap di daftar belanja agar bisa dicoba lagi.';
  }

  @override
  String get shoppingPutAwayFailedBadge => 'Coba simpan lagi';

  @override
  String get pantryInStock => 'Tersedia';

  @override
  String get pantryMightBeOut => 'Mungkin habis';

  @override
  String get pantrySmartAddHint => 'cth. 500 g yogurt, 2 gelas tepung…';

  @override
  String get pantryQuickAddTitle => 'Tambah cepat';

  @override
  String get pantryAddItem => 'Tambah ke stok';

  @override
  String get pantryStatusReady => 'Ada';

  @override
  String get pantryStatusUnsure => 'Tidak yakin';

  @override
  String get pantryStatusOut => 'Stok Habis';

  @override
  String get pantryConfirmAvailability => 'Konfirmasi ketersediaan';

  @override
  String pantryUnsureSubtitle(Object amount) {
    return 'Kemungkinan masih ada ($amount)';
  }

  @override
  String get pantryExpiringSoon => 'Segera kedaluwarsa';

  @override
  String get pantryShelfLifeDays => 'Masa Simpan (Hari)';

  @override
  String get pantryShelfLifeHint => 'cth. 7';

  @override
  String get requiredHardware => 'Peralatan Diperlukan';

  @override
  String missingHardwareWarning(Object hardware) {
    return 'Anda kekurangan beberapa peralatan yang diperlukan: $hardware';
  }

  @override
  String get pantryGroupBy => 'Kelompokkan';

  @override
  String get pantryGroupStatus => 'Status';

  @override
  String get pantryGroupCategory => 'Kategori';

  @override
  String get pantryGroupStorage => 'Tempat simpan';

  @override
  String get categoryProduce => 'Sayur & Buah';

  @override
  String get categoryProtein => 'Protein';

  @override
  String get categoryPantry => 'Bahan Kering';

  @override
  String get categoryDairy => 'Susu & Olahannya';

  @override
  String get categoryFrozen => 'Beku';

  @override
  String get categoryBeverages => 'Minuman';

  @override
  String get categoryOther => 'Lainnya';

  @override
  String get storagePantry => 'Rak dapur';

  @override
  String get storageFridge => 'Kulkas';

  @override
  String get storageFrozen => 'Freezer';

  @override
  String get storageDry => 'Tempat kering';

  @override
  String get storageOther => 'Lainnya';

  @override
  String pantrySummary(Object ready, Object total, Object unsure) {
    return '$total item stok - $ready tersedia - $unsure tidak yakin';
  }

  @override
  String get pantryAddSheetTitle => 'Tambah ke stok';

  @override
  String get pantryItemAdded => 'Ditambahkan ke stok';

  @override
  String get pantryScanComingSoon => 'Fitur scan segera hadir';

  @override
  String get pantryEmptyTitle => 'Isi stok dapurmu';

  @override
  String get pantryEmptyMessage => 'Tambahkan bahan yang kamu simpan di rumah agar Slera bisa melacak yang siap dipakai, yang mungkin menipis, dan yang perlu masuk daftar belanja.';

  @override
  String get pantryEmptyInStock => 'Tambah item di atas untuk mulai pantau stok dapurmu.';

  @override
  String get pantryEmptyUncertain => 'Item yang tidak terlalu yakin stoknya akan muncul di sini.';

  @override
  String get pantryEmptyOut => 'Item yang sudah habis akan muncul di sini.';

  @override
  String get dismissAlarm => 'Matikan Alarm';

  @override
  String get cancelCooking => 'Batal Masak?';

  @override
  String get cancelCookingProgressLost => 'Progres masakmu saat ini akan hilang.';

  @override
  String get cookingHandsFreeMode => 'Mode bebas tangan';

  @override
  String get cookingLargeTypeMode => 'Mode teks besar';

  @override
  String get cookingShowIngredients => 'Bahan';

  @override
  String get cookingPauseTimers => 'Jeda timer';

  @override
  String get cookingResumeTimers => 'Lanjut timer';

  @override
  String get voiceControlPermissionDenied => 'Mikrofon diblokir. Ketuk untuk buka Pengaturan.';

  @override
  String get voiceControlInitializing => 'Menyiapkan kontrol suara...';

  @override
  String get voiceControlListening => 'Mendengarkan perintah dapur';

  @override
  String get voiceControlTapToResume => 'Suara dijeda. Ketuk untuk lanjut.';

  @override
  String get voiceGuideSettingsTitle => 'Panduan suara';

  @override
  String get voiceGuideSettingsSubtitle => 'Bacaan langkah masak, konfirmasi, timer, dan bahasa';

  @override
  String get voiceGuideEnabled => 'Panduan suara';

  @override
  String get voiceGuideEnabledSubtitle => 'Izinkan Slera berbicara saat memasak bebas tangan.';

  @override
  String get voiceAutoReadNextStep => 'Bacakan langkah berikutnya otomatis';

  @override
  String get voiceAutoReadNextStepSubtitle => 'Bacakan langkah baru setelah perintah lanjut atau kembali.';

  @override
  String get voiceConfirmActions => 'Konfirmasi tindakan dengan suara';

  @override
  String get voiceConfirmActionsSubtitle => 'Ucapkan konfirmasi singkat untuk drawer dan perintah pemulihan.';

  @override
  String get voiceTimerAnnouncements => 'Pengumuman timer';

  @override
  String get voiceTimerAnnouncementsSubtitle => 'Ucapkan timer mulai, jeda, berhenti, sisa waktu, dan tambahan waktu.';

  @override
  String get voiceGuideLanguage => 'Bahasa suara';

  @override
  String get voiceGuideLanguageApp => 'Aplikasi';

  @override
  String get voiceGuideSpeechRate => 'Kecepatan bicara';

  @override
  String voiceGuideSpeechRateValue(String rate) {
    return '${rate}x';
  }

  @override
  String get voiceItemTitle => 'Tambah dengan suara';

  @override
  String get voiceItemListening => 'Mendengarkan item...';

  @override
  String get voiceItemTapToStart => 'Ketuk mikrofon dan ucapkan satu item stok atau belanja.';

  @override
  String get voiceItemTranscriptLabel => 'Terdengar';

  @override
  String get voiceItemEmptyTranscript => 'Ucapkan seperti \"dua telur\" atau \"500 gram ayam\".';

  @override
  String get voiceItemReview => 'Tinjau item';

  @override
  String get voiceItemTryAgain => 'Coba lagi';

  @override
  String get voiceItemPermissionDenied => 'Mikrofon diblokir. Aktifkan di Pengaturan untuk menambah item dengan suara.';

  @override
  String get voiceItemUnavailable => 'Pengenalan suara belum tersedia saat ini.';

  @override
  String voiceItemExample(Object example) {
    return 'Contoh: $example';
  }

  @override
  String voiceItemAddCount(Object count) {
    return 'Tambah $count';
  }

  @override
  String get confirm => 'Konfirmasi';

  @override
  String get portionSize => 'Ukuran porsi';

  @override
  String get notes => 'Catatan';

  @override
  String get recipeNotes => 'Catatan resep';

  @override
  String get detailed => 'Detail';

  @override
  String get smart => 'Sederhana';

  @override
  String get smartHint => 'cth. 500g ayam, atau satu item per baris';

  @override
  String get recipeBasics => 'Info dasar resep';

  @override
  String get tagsAndCategories => 'Tag & Kategori';

  @override
  String get addTag => 'Tambah tag';

  @override
  String get clearDraft => 'Hapus draf';

  @override
  String get upload => 'Unggah';

  @override
  String get allIngredientsInStock => 'Semua bahan tersedia';

  @override
  String get pantryOnly => 'Hanya Stok Dapur';

  @override
  String get zeroSpend => 'Tanpa Belanja';

  @override
  String get pantryOnlyDescription => 'Lihat resep yang bisa dimasak dengan stok yang ada';

  @override
  String get filterReadyToCook => 'Siap Dimasak';

  @override
  String get filterMissingOneOrTwo => 'Kurang 1-2 bahan';

  @override
  String get readyToCook => 'Siap dimasak';

  @override
  String get recipeTrustCreator => 'Resep kreator';

  @override
  String get recipeTrustImported => 'Sumber impor';

  @override
  String get recipeTrustAiVariation => 'Variasi AI';

  @override
  String get recipeTrustSourceLinked => 'Sumber tertaut';

  @override
  String get recipeTrustPublic => 'Resep publik';

  @override
  String get inStock => 'Tersedia';

  @override
  String get ingredientNote => 'Catatan';

  @override
  String get ingredientNoteHint => 'cth. potong halus';

  @override
  String get portionSizeHint => 'cth. 250g / mangkuk';

  @override
  String get recipeNotesHint => 'Instruksi khusus atau variasi...';

  @override
  String get tagHint => 'cth. Hemat, Cepat';

  @override
  String get finish => 'Selesai';

  @override
  String get back => 'Kembali';

  @override
  String get nextStep => 'Langkah Berikutnya';

  @override
  String get enjoyYourMeal => 'Selamat makan!';

  @override
  String get addTimer => 'Tambah timer';

  @override
  String get addImage => 'Tambah gambar';

  @override
  String get addPhoto => 'Tambah foto';

  @override
  String get minutes => 'menit';

  @override
  String get customTimer => 'Timer kustom';

  @override
  String get stepVideoUrl => 'URL video langkah';

  @override
  String get likes => 'Suka';

  @override
  String get comments => 'Komentar';

  @override
  String get share => 'Bagikan';

  @override
  String get saveToCollection => 'Simpan ke daftar';

  @override
  String get addToPlan => 'Tambah ke rencana';

  @override
  String get planToCook => 'Rencana masak';

  @override
  String get cookingPlans => 'Rencana Masak';

  @override
  String get activeCooking => 'Sedang dimasak';

  @override
  String get cookAsap => 'Masak Segera';

  @override
  String get planned => 'Direncanakan';

  @override
  String get plan => 'Rencana';

  @override
  String get calendar => 'Kalender';

  @override
  String get history => 'Riwayat';

  @override
  String get notifications => 'Notifikasi';

  @override
  String get today => 'Hari ini';

  @override
  String get yesterday => 'Kemarin';

  @override
  String get lastWeek => 'Minggu lalu';

  @override
  String get longTimeAgo => 'Sudah lama';

  @override
  String get activityStatsThisMonth => 'Bulan ini';

  @override
  String get activityStatsShoppingSpend => 'Belanja';

  @override
  String get activityStatsCookingCost => 'Biaya masak';

  @override
  String get activityStatsCooked => 'Dimasak';

  @override
  String activityStatsCookedCount(Object count) {
    return '$count kali masak';
  }

  @override
  String get activityStatsAverageServing => 'Rata-rata / porsi';

  @override
  String get activityStatsNoPriceData => 'Belum ada harga';

  @override
  String activityStatsMissingPrices(Object count) {
    return '$count harga bahan dari resep yang dimasak masih belum ada.';
  }

  @override
  String get shoppingHistory => 'Riwayat Belanja';

  @override
  String get cookingHistory => 'Riwayat Masak';

  @override
  String get noSavedRecipes => 'Belum ada resep disimpan';

  @override
  String get savedRecipes => 'Resep Disimpan';

  @override
  String get noPlansYet => 'Belum ada rencana';

  @override
  String get noPlansYetMessage => 'Rencanakan resep yang ingin kamu masak, lalu Slera akan mengaturnya sebagai sedang dimasak, secepatnya, atau terjadwal.';

  @override
  String get noHistoryYet => 'Belum ada riwayat';

  @override
  String get noHistoryYetMessage => 'Belanja dan sesi masak yang selesai akan muncul di sini agar kamu bisa melihat lagi apa yang pernah dibeli atau dimasak.';

  @override
  String get customServings => 'Kustom...';

  @override
  String get enterServings => 'Masukkan jumlah porsi';

  @override
  String viewOriginalOn(Object source) {
    return 'Lihat aslinya di $source';
  }

  @override
  String get personalizeWithAi => 'Personalisasi dengan AI';

  @override
  String get customGoal => 'Tujuan khusus...';

  @override
  String get enterCustomGoal => 'Apa yang ingin kamu ubah?';

  @override
  String get lowerCalorie => 'Rendah kalori';

  @override
  String get budgetFriendly => 'Lebih hemat';

  @override
  String get halalVersion => 'Versi halal';

  @override
  String get veganVersion => 'Versi vegan';

  @override
  String get variations => 'Variasi';

  @override
  String get addAComment => 'Tambah komentar...';

  @override
  String get post => 'Kirim';

  @override
  String get noCommentsYet => 'Belum ada komentar';

  @override
  String replyingTo(Object name) {
    return 'Membalas ke $name';
  }

  @override
  String get hideReplies => 'Sembunyikan balasan';

  @override
  String viewCountReplies(Object count) {
    return 'Lihat $count balasan';
  }

  @override
  String get justNow => 'Baru saja';

  @override
  String minuteShort(Object count) {
    return '${count}m';
  }

  @override
  String hourShort(Object count) {
    return '${count}j';
  }

  @override
  String dayShort(Object count) {
    return '${count}h';
  }

  @override
  String get reply => 'Balas';

  @override
  String get like => 'Suka';

  @override
  String get noFollowersYet => 'Belum ada pengikut';

  @override
  String get noFollowingYet => 'Belum mengikuti siapapun';

  @override
  String get userHasNoFollowers => 'Pengguna ini belum memiliki pengikut.';

  @override
  String get userFollowsNoOne => 'Pengguna ini belum mengikuti siapapun.';

  @override
  String get missingIngredients => 'Bahan yang kurang';

  @override
  String get movedToActiveCooking => 'Dipindah ke Sedang Dimasak';

  @override
  String get addedToMealPlan => 'Ditambahkan ke rencana masak';

  @override
  String get markedAsCookAsap => 'Ditandai sebagai Masak Segera';

  @override
  String get removedFromPlan => 'Dihapus dari rencana';

  @override
  String get removedFromSaved => 'Dihapus dari simpanan';

  @override
  String get savedToCollection => 'Disimpan ke daftar';

  @override
  String get finishCooking => 'Selesai masak';

  @override
  String get cookingFinished => 'Masak selesai! Resep dipindah ke riwayat.';

  @override
  String get leftoversSaveTitle => 'Simpan sisa makanan?';

  @override
  String get leftoversSaveMessage => 'Tambahkan sisa makanan ke stok dapur dengan pengingat kulkas 2 hari.';

  @override
  String get leftoversNone => 'Tidak ada sisa';

  @override
  String get leftoversSaveFailed => 'Sisa makanan belum bisa disimpan. Tambahkan dari Stok Dapur saat siap.';

  @override
  String get tapToView => 'Ketuk untuk melihat';

  @override
  String get listAnd => 'dan';

  @override
  String get listMore => 'lainnya';

  @override
  String get pantryRecommendationMatch => 'Cocok dengan stok dapur';

  @override
  String get pantryRecommendationReady => 'Siap dimasak dari stok dapur.';

  @override
  String get pantryRecommendationConfirmMatches => 'Beberapa kecocokan stok perlu dikonfirmasi.';

  @override
  String get pantryRecommendationHiddenVegan => 'Disembunyikan karena preferensi vegan';

  @override
  String get pantryRecommendationHiddenVegetarian => 'Disembunyikan karena preferensi vegetarian';

  @override
  String pantryRecommendationConfidenceWarning(Object confidencePercent, Object name) {
    return 'Periksa $name; keyakinan stok $confidencePercent%.';
  }

  @override
  String pantryRecommendationBudgetWarning(Object currency) {
    return 'Bahan yang kurang mungkin melewati target anggaran $currency.';
  }

  @override
  String pantryRecommendationUsesSoon(Object ingredients) {
    return 'Memakai $ingredients, yang sebaiknya segera dimasak.';
  }

  @override
  String pantryRecommendationNeedsIngredients(Object count) {
    return 'Butuh $count bahan sebelum dimasak.';
  }

  @override
  String pantryRecommendationMissingCost(Object amount, Object currency) {
    return 'Bahan yang kurang diperkirakan $currency $amount.';
  }

  @override
  String pantryRecommendationMatchesIngredients(Object count) {
    return 'Cocok dengan $count bahan di stok dapur.';
  }

  @override
  String pantryRecommendationContainsAllergy(Object allergy) {
    return 'Mengandung alergi: $allergy';
  }

  @override
  String pantryRecommendationConflictsFoodRule(Object prohibition) {
    return 'Bertentangan dengan aturan makan: $prohibition';
  }

  @override
  String get cookingDeductionTitle => 'Konfirmasi Bahan Digunakan';

  @override
  String get cookingDeductionMessage => 'Sesuaikan apa yang benar-benar Anda gunakan agar stok dapur tetap akurat.';

  @override
  String get cookingDeductionUsed => 'Digunakan';

  @override
  String get cookingDeductionSkip => 'Lewati pembaruan stok';

  @override
  String get undo => 'Urungkan';

  @override
  String get pantryChangesRestored => 'Perubahan stok dipulihkan.';

  @override
  String get pantryUpdateConflict => 'Item stok ini berubah di perangkat lain. Periksa stok terbaru lalu coba lagi.';

  @override
  String get shoppingUpdateConflict => 'Daftar belanjamu berubah di perangkat lain. Periksa daftar terbaru lalu coba lagi.';

  @override
  String get groupByRecipe => 'Kelompokkan per resep';

  @override
  String get makeHalal => 'Jadikan halal';

  @override
  String get alternativeIngredient => 'Bahan alternatif';

  @override
  String servingsScaled(Object count) {
    return 'Disesuaikan untuk $count porsi';
  }

  @override
  String servingsScaledFrom(Object count) {
    return 'dari resep $count porsi';
  }

  @override
  String get personalizationLoadError => 'Profil dapur kamu tidak bisa dimuat.';

  @override
  String get personalizationTitleSettings => 'Personalisasi';

  @override
  String get personalizationTitleOnboarding => 'Sesuaikan Slera untukmu';

  @override
  String get personalizationSkip => 'Lewati';

  @override
  String get personalizationIntro => 'Ceritakan preferensimu agar Slera bisa menyesuaikan resep, belanja, dan konten yang tepat untukmu.';

  @override
  String get personalizationEatingStyle => 'Gaya makan';

  @override
  String get personalizationFoodProhibitions => 'Pantangan makanan';

  @override
  String get personalizationAllergies => 'Alergi';

  @override
  String get personalizationFavoriteLanes => 'Favorit masakan';

  @override
  String get personalizationCookingConfidence => 'Kemampuan memasak';

  @override
  String get personalizationShoppingBudget => 'Anggaran belanja';

  @override
  String get favoriteStaples => 'Bahan dapur andalan';

  @override
  String get essentialShoppingItems => 'Bahan belanja penting';

  @override
  String get dislikedIngredients => 'Bahan yang tidak disukai';

  @override
  String get personalizationStapleLabel => 'Bahan andalanmu';

  @override
  String get personalizationSaveChanges => 'Simpan perubahan';

  @override
  String get personalizationStartCooking => 'Mulai memasak';

  @override
  String onboardingStepProgress(Object current, Object total) {
    return 'Langkah $current dari $total';
  }

  @override
  String get continueAction => 'Lanjut';

  @override
  String get complete => 'Selesai';

  @override
  String personalizationSaveFailed(Object error) {
    return 'Gagal menyimpan: $error';
  }

  @override
  String personalizationSkipFailed(Object error) {
    return 'Gagal melewati: $error';
  }

  @override
  String get personalizationRegionTitle => 'Di mana kamu tinggal?';

  @override
  String get personalizationRegionSubtitle => 'Ini otomatis mengatur mata uang, sistem satuan, dan bahan pokok lokal.';

  @override
  String get personalizationCityTitle => 'Kota atau Kabupaten';

  @override
  String get personalizationCitySubtitle => 'Mengaktifkan akurasi harga pasar hiper-lokal dan intelijen bahan pangan.';

  @override
  String get personalizationCityCustomHint => 'Ketik nama kota atau kabupaten lain...';

  @override
  String get personalizationDetailedLocationTitle => 'Lokasi Detail (Opsional)';

  @override
  String get personalizationDetailedLocationSubtitle => 'Kecamatan, kelurahan, atau alamat untuk akurasi intelijen pasar lokal.';

  @override
  String get personalizationDistrictLabel => 'Kecamatan / District';

  @override
  String get personalizationDistrictHint => 'contoh: Kebayoran Baru, Gubeng';

  @override
  String get personalizationSubdistrictLabel => 'Kelurahan / Desa';

  @override
  String get personalizationSubdistrictHint => 'contoh: Gandaria Utara, Baratajaya';

  @override
  String get personalizationAddressLabel => 'Alamat Jalan / Tempat';

  @override
  String get personalizationAddressHint => 'contoh: Jl. Senopati No. 12';

  @override
  String get quantityDisplayTitle => 'Bagaimana Slera menampilkan takaran?';

  @override
  String get quantityDisplaySubtitle => 'Pilih gaya yang paling mudah saat memasak.';

  @override
  String get quantityDisplayFraction => 'Pecahan (1 1/2 cup)';

  @override
  String get quantityDisplayDecimal => 'Desimal (1.50 cup)';

  @override
  String get regionIndonesia => 'Indonesia';

  @override
  String get regionUsa => 'AS';

  @override
  String get regionUk => 'UK';

  @override
  String get regionEurope => 'Eropa';

  @override
  String get regionAustralia => 'Australia';

  @override
  String get regionJapan => 'Jepang';

  @override
  String get regionKorea => 'Korea';

  @override
  String get regionMexico => 'Meksiko';

  @override
  String get regionIndia => 'India';

  @override
  String get regionOther => 'Lainnya';

  @override
  String get householdSizeTitle => 'Jumlah anggota rumah';

  @override
  String get householdSizeSubtitle => 'Slera memakai ini untuk menyesuaikan porsi resep otomatis.';

  @override
  String get personSingular => 'Orang';

  @override
  String get personPlural => 'Orang';

  @override
  String get hardwareTitle => 'Peralatan dapur';

  @override
  String get hardwareSubtitle => 'Resep yang perlu alat yang belum kamu punya akan diturunkan prioritasnya atau diadaptasi.';

  @override
  String get hardwareCustomHint => 'Tambah alat lain';

  @override
  String get shoppingHabitsTitle => 'Kebiasaan belanja';

  @override
  String get shoppingHabitsSubtitle => 'Biasanya kamu belanja bahan makanan bagaimana?';

  @override
  String get dietaryCustomHint => 'Tambah gaya makan lain';

  @override
  String get restrictionsTitle => 'Batasan';

  @override
  String get restrictionsSubtitle => 'Apa yang tidak boleh Slera tampilkan untukmu?';

  @override
  String get prohibitions => 'Pantangan';

  @override
  String get prohibitionsSubtitle => 'Bahan apa yang harus Slera hindari untukmu?';

  @override
  String get allergies => 'Alergi';

  @override
  String get allergiesSubtitle => 'Alergi apa yang perlu Slera perhatikan?';

  @override
  String get prohibitionCustomHint => 'Tambah pantangan lain';

  @override
  String get allergyCustomHint => 'Tambah alergi lain';

  @override
  String get cuisineGoalsTitle => 'Rasa dan tujuan';

  @override
  String get cuisineGoalsSubtitle => 'Ceritakan rasa yang kamu suka dan target yang ingin kamu capai.';

  @override
  String get favoriteCuisines => 'Masakan favorit';

  @override
  String get favoriteCuisinesSubtitle => 'Masakan apa yang perlu membentuk rekomendasimu?';

  @override
  String get primaryGoals => 'Tujuan utama';

  @override
  String get primaryGoalsSubtitle => 'Apa yang paling ingin kamu dibantu oleh Slera?';

  @override
  String get cuisineCustomHint => 'Tambah masakan lain';

  @override
  String get mealFocusTitle => 'Fokus makan';

  @override
  String get mealFocusSubtitle => 'Makanan apa yang paling sering kamu masak?';

  @override
  String verificationInstruction(Object email) {
    return 'Silakan cek $email dan klik tautan verifikasi untuk lanjut.';
  }

  @override
  String get verificationCheckingStatus => 'Memeriksa status...';

  @override
  String get verificationWaitingStatus => 'Menunggu verifikasi...';

  @override
  String get checkVerificationStatus => 'Cek status verifikasi';

  @override
  String resendEmailCountdown(Object seconds) {
    return 'Kirim ulang email dalam ${seconds}d';
  }

  @override
  String get resendVerificationEmail => 'Kirim ulang email verifikasi';

  @override
  String get authLoginSubtitle => 'Masukkan detail akunmu dan kembali ke dapurmu.';

  @override
  String get authRegisterSubtitle => 'Buat profil Slera dan mulai memasak dengan AI.';

  @override
  String get planOptionsTitle => 'Opsi paket tersedia';

  @override
  String planOptionCredits(Object monthly) {
    return '$monthly Sparks bulanan';
  }

  @override
  String planOptionDaily(Object daily) {
    return '$daily batas harian';
  }

  @override
  String planOptionAccounts(num count) {
    return '$count akun';
  }

  @override
  String planOptionKitchens(num count) {
    return '$count dapur';
  }

  @override
  String get planOptionPooled => 'Sparks dapur bersama';

  @override
  String get planOptionSolo => 'Sparks untuk satu akun';

  @override
  String get recipeParser => 'Impor Resep';

  @override
  String get magicAiParser => 'Impor dengan AI';

  @override
  String get pasteLinkOrText => 'Tempel link resep...';

  @override
  String get aiParsedResult => 'Hasil Analisis AI';

  @override
  String get importToCommunity => 'Impor ke Komunitas Slera';

  @override
  String get errorRecipeEvidenceMissing => 'Slera tidak dapat membaca bukti resep yang cukup dari URL ini. Coba tautan resep lain.';

  @override
  String get errorLinkUnavailable => 'Link resep ini belum didukung. Coba URL resep lain.';

  @override
  String get errorRecipeUrlRequired => 'Tempel hanya satu URL resep untuk diimpor.';

  @override
  String get errorNoRecipeContent => 'Tidak ada konten resep yang ditemukan di tautan ini. Pastikan tautan tersebut mengarah ke resep dengan bahan dan langkah-langkah.';

  @override
  String get recipeImported => 'Resep berhasil diimpor ke koleksi komunitas';

  @override
  String get failedToParse => 'Resep gagal dianalisis';

  @override
  String get minimize => 'Perkecil';

  @override
  String get openRecipe => 'Buka resep';

  @override
  String get recipeImportHint => 'Slera akan cek link yang sudah ada terlebih dahulu, lalu memproses halaman resep yang didukung di latar belakang.';

  @override
  String get checkingExistingRecipe => 'Mengecek apakah resep ini sudah ada di Slera...';

  @override
  String get parsingInBackground => 'Sedang diproses di latar belakang. Kamu bisa mengecilkan ini dan tetap pakai Slera.';

  @override
  String get existingRecipeFound => 'Sumber ini sudah pernah diimpor';

  @override
  String get recipeImportPriceCoverageTitle => 'Pratinjau harga bahan';

  @override
  String recipeImportPriceCoverageSummary(Object amount, Object count, Object total) {
    return '$count dari $total bahan punya estimasi. Subtotal harga: $amount';
  }

  @override
  String get translateRecipe => 'Terjemahkan resep';

  @override
  String get showOriginalRecipe => 'Tampilkan aslinya';

  @override
  String get translatingRecipe => 'Menerjemahkan resep...';

  @override
  String byAuthor(String authorName) {
    return 'oleh $authorName';
  }

  @override
  String get personalizationSubtitle => 'Preferensi, pantangan, alergi';

  @override
  String get dietaryBalanced => 'Seimbang';

  @override
  String get dietaryVegetarian => 'Vegetarian';

  @override
  String get dietaryVegan => 'Vegan';

  @override
  String get dietaryHighProtein => 'Tinggi protein';

  @override
  String get dietaryLowCarb => 'Rendah karbo';

  @override
  String get dietaryHalal => 'Halal';

  @override
  String get dietaryKeto => 'Keto';

  @override
  String get dietaryPaleo => 'Paleo';

  @override
  String get dietaryMediterranean => 'Mediterania';

  @override
  String get dietaryKosher => 'Kosher';

  @override
  String get dietaryJain => 'Jain';

  @override
  String get dietaryPescetarian => 'Pesketarian';

  @override
  String get prohibitionPork => 'Babi';

  @override
  String get prohibitionAlcohol => 'Alkohol';

  @override
  String get prohibitionBeef => 'Sapi';

  @override
  String get prohibitionShellfish => 'Kerang';

  @override
  String get prohibitionDairy => 'Produk susu';

  @override
  String get prohibitionGluten => 'Gluten';

  @override
  String get prohibitionMeat => 'Daging';

  @override
  String get prohibitionPoultry => 'Unggas';

  @override
  String get prohibitionSugar => 'Gula tambahan';

  @override
  String get allergyPeanuts => 'Kacang tanah';

  @override
  String get allergyTreeNuts => 'Kacang-kacangan';

  @override
  String get allergyEgg => 'Telur';

  @override
  String get allergySoy => 'Kedelai';

  @override
  String get allergySeafood => 'Makanan laut';

  @override
  String get allergySesame => 'Wijen';

  @override
  String get allergyMustard => 'Mustard';

  @override
  String get allergyCelery => 'Seledri';

  @override
  String get allergyLupin => 'Lupin';

  @override
  String get allergySulphites => 'Sulfit';

  @override
  String get cuisineIndonesian => 'Indonesia';

  @override
  String get cuisineJapanese => 'Jepang';

  @override
  String get cuisineKorean => 'Korea';

  @override
  String get cuisineItalian => 'Italia';

  @override
  String get cuisineMiddleEastern => 'Timur Tengah';

  @override
  String get cuisineMexican => 'Meksiko';

  @override
  String get cuisineIndian => 'India';

  @override
  String get cuisineFrench => 'Prancis';

  @override
  String get cuisineChinese => 'Tionghoa';

  @override
  String get cuisineThai => 'Thailand';

  @override
  String get cuisineVietnamese => 'Vietnam';

  @override
  String get cuisineMediterranean => 'Mediterania';

  @override
  String get cuisineAfrican => 'Afrika';

  @override
  String get cuisineAmerican => 'Amerika';

  @override
  String get cuisineQuickMeals => 'Masak cepat';

  @override
  String get hardwareOven => 'Oven';

  @override
  String get hardwareAirFryer => 'Air fryer';

  @override
  String get hardwareSlowCooker => 'Slow cooker';

  @override
  String get hardwareInstantPot => 'Instant Pot';

  @override
  String get hardwareMicrowave => 'Microwave';

  @override
  String get hardwareBlender => 'Blender';

  @override
  String get hardwareFoodProcessor => 'Food processor';

  @override
  String get hardwareRiceCooker => 'Penanak nasi';

  @override
  String get hardwareToaster => 'Toaster';

  @override
  String get hardwareGrill => 'Grill';

  @override
  String get hardwareSteamer => 'Kukusan';

  @override
  String get hardwareKettle => 'Ketel';

  @override
  String get hardwareImmersionBlender => 'Blender tangan';

  @override
  String get hardwarePressureCooker => 'Panci presto';

  @override
  String get hardwareKitchenScale => 'Timbangan dapur';

  @override
  String get hardwareMeatThermometer => 'Termometer daging';

  @override
  String get hardwareWok => 'Wok';

  @override
  String get hardwareCastIronSkillet => 'Wajan besi';

  @override
  String get shoppingDailyFresh => 'Belanja segar harian';

  @override
  String get shoppingWeekly => 'Belanja mingguan';

  @override
  String get shoppingBiweekly => 'Dua mingguan';

  @override
  String get shoppingMonthlyBulk => 'Belanja bulanan';

  @override
  String get shoppingOnlineDelivery => 'Belanja online';

  @override
  String get shoppingFarmersMarket => 'Pasar tani';

  @override
  String get shoppingBulk => 'Belanja grosir';

  @override
  String get shoppingPrepBatches => 'Persiapan batch';

  @override
  String get shoppingBudgetConscious => 'Hemat budget';

  @override
  String get shoppingOrganicPreferred => 'Utamakan organik';

  @override
  String get dietaryGlutenFree => 'Bebas gluten';

  @override
  String get dietaryDairyFree => 'Bebas susu';

  @override
  String get dietaryLowFodmap => 'Low-FODMAP';

  @override
  String get dietaryPescatarian => 'Peskatarian';

  @override
  String get dietaryHighFiber => 'Tinggi serat';

  @override
  String get dietaryLowSodium => 'Rendah sodium';

  @override
  String get prohibitionCaffeine => 'Kafein';

  @override
  String get prohibitionArtificialSweeteners => 'Pemanis buatan';

  @override
  String get allergyCorianderCilantro => 'Ketumbar / daun ketumbar';

  @override
  String get cuisineSpanish => 'Spanyol';

  @override
  String get cuisineGreek => 'Yunani';

  @override
  String get cuisineTurkish => 'Turki';

  @override
  String get cuisineBrazilian => 'Brasil';

  @override
  String get goalSaveMoney => 'Hemat uang';

  @override
  String get goalSaveTime => 'Hemat waktu';

  @override
  String get goalLearnToCook => 'Belajar memasak';

  @override
  String get goalHealthyLiving => 'Hidup sehat';

  @override
  String get goalMealPrep => 'Meal prep';

  @override
  String get goalTryNewFlavors => 'Coba rasa baru';

  @override
  String get goalReduceWaste => 'Kurangi sampah makanan';

  @override
  String get goalCookingForKids => 'Masak untuk anak';

  @override
  String get goalEatMoreVeggies => 'Makan lebih banyak sayur';

  @override
  String get goalBuildMuscle => 'Bangun otot';

  @override
  String get goalReduceSugar => 'Kurangi gula';

  @override
  String get goalMasterTechniques => 'Kuasai teknik masak';

  @override
  String get mealBreakfast => 'Sarapan';

  @override
  String get mealBrunch => 'Brunch';

  @override
  String get mealLunch => 'Makan siang';

  @override
  String get mealDinner => 'Makan malam';

  @override
  String get mealSnacks => 'Camilan';

  @override
  String get mealDesserts => 'Dessert';

  @override
  String get mealAppetizers => 'Hidangan pembuka';

  @override
  String get mealDrinks => 'Minuman';

  @override
  String get mealBaking => 'Baking';

  @override
  String get mealMidnightSnack => 'Camilan malam';

  @override
  String get mealPreWorkout => 'Sebelum olahraga';

  @override
  String get mealPostWorkout => 'Sesudah olahraga';

  @override
  String get skillBeginner => 'Pemula';

  @override
  String get skillComfortable => 'Mahir';

  @override
  String get skillAdvanced => 'Ahli';

  @override
  String get budgetBudget => 'Hemat';

  @override
  String get budgetFlexible => 'Fleksibel';

  @override
  String get budgetPremium => 'Premium';

  @override
  String get retry => 'Coba lagi';

  @override
  String get personalizationWarningTitle => 'Peringatan Personalisasi';

  @override
  String containsAllergen(Object allergens) {
    return 'Resep ini mungkin mengandung bahan yang kamu alergi: $allergens';
  }

  @override
  String containsProhibition(Object prohibitions) {
    return 'Resep ini mungkin mengandung bahan yang kamu hindari: $prohibitions';
  }

  @override
  String pantryAllergenWarning(Object name) {
    return 'Peringatan Alergi: $name';
  }

  @override
  String get pantryPersonalizedStaple => 'Bahan dapur andalanmu';

  @override
  String get shoppingPersonalizedEssential => 'Bahan penting sesuai preferensimu';

  @override
  String shoppingAllergenWarning(Object name) {
    return 'Perhatian: $name termasuk dalam daftar alergimu';
  }

  @override
  String get deleteAccount => 'Hapus Akun';

  @override
  String get deleteAccountConfirmation => 'Apakah Anda yakin ingin menghapus akun Anda? Tindakan ini permanen dan semua data Anda (resep, stok dapur, riwayat) akan hilang selamanya.';

  @override
  String get deleteAccountSuccess => 'Akun Anda telah berhasil dihapus.';

  @override
  String get forgotPassword => 'Lupa kata sandi';

  @override
  String get forgotPasswordInstruction => 'Masukkan alamat email Anda dan kami akan mengirimkan tautan untuk mengatur ulang kata sandi Anda.';

  @override
  String get sendResetLink => 'Kirim tautan reset';

  @override
  String get resetLinkSent => 'Tautan reset kata sandi telah dikirim! Silakan periksa kotak masuk email Anda.';

  @override
  String get resetLinkSentDetail => 'Instruksi reset sudah dikirim ke email Anda. Silakan cek folder spam jika belum menerimanya sebentar lagi.';

  @override
  String get backToLogin => 'Kembali ke login';

  @override
  String get bio => 'Bio';

  @override
  String get tellUsAboutYourself => 'Ceritakan tentang diri Anda...';

  @override
  String get location => 'Lokasi';

  @override
  String get price => 'Harga';

  @override
  String get city => 'Kota';

  @override
  String get district => 'Kecamatan';

  @override
  String get subdistrict => 'Kelurahan';

  @override
  String get totalPrice => 'Total Harga';

  @override
  String get shoppingRegionalEstimate => 'Estimasi regional';

  @override
  String get shoppingGeneratedNationalEstimate => 'Estimasi nasional AI';

  @override
  String get shoppingEstimatedRange => 'Rentang estimasi';

  @override
  String get shoppingRegionalPriceCoverage => 'item diestimasi dari harga lokal';

  @override
  String get shoppingEstimatedPriceCoverage => 'item diestimasi';

  @override
  String get shoppingBudgetWatch => 'Pantau budget: harga toko bisa berubah';

  @override
  String shoppingPriceTrustLine(Object generatedCount, Object indexedCount, Object missingCount, Object scope, Object userCount) {
    return 'Alasannya: $userCount tersimpan, $indexedCount terindeks, $generatedCount AI, $missingCount belum ada harga · $scope';
  }

  @override
  String get shoppingPreferredStoreEstimate => 'Estimasi toko pilihan';

  @override
  String get detailedLocation => 'Lokasi Detail';

  @override
  String get website => 'Situs web';

  @override
  String get socialLinks => 'Tautan Sosial';

  @override
  String get changePassword => 'Ubah kata sandi';

  @override
  String get verifyEmail => 'Verifikasi email';

  @override
  String get verificationEmailSent => 'Email verifikasi telah dikirim! Silakan periksa kotak masuk Anda.';

  @override
  String get chatNoMessagesYet => 'Belum ada pesan.';

  @override
  String get chatNoMessagesYetMessage => 'Mulai percakapan dengan pengguna lain untuk berbagi resep, foto, dan ide makan di satu tempat.';

  @override
  String get householdNoHousehold => 'Rumah tangga tidak ditemukan';

  @override
  String get householdNoHouseholdMessage => 'Profil dapurmu sedang disiapkan. Jika ini memakan waktu terlalu lama, silakan coba masuk kembali.';

  @override
  String get chatStartConversation => 'Mulai percakapan.';

  @override
  String get chatSearchUsersHint => 'Cari pengguna...';

  @override
  String get chatSearchUsersEmpty => 'Mulai ketik untuk mencari pengguna';

  @override
  String get chatNoUsersFound => 'Pengguna tidak ditemukan';

  @override
  String get chatMessageHint => 'Tulis pesan...';

  @override
  String get chatSearchMessages => 'Cari pesan';

  @override
  String get chatSearchMessagesHint => 'Cari pesan...';

  @override
  String get chatNoMessagesFound => 'Pesan tidak ditemukan';

  @override
  String get chatDeleteForMe => 'Hapus untuk Saya';

  @override
  String get chatDeleteForEveryone => 'Hapus untuk Semua';

  @override
  String get chatForward => 'Teruskan';

  @override
  String get chatSelect => 'Pilih';

  @override
  String chatSelected(Object count) {
    return '$count dipilih';
  }

  @override
  String get chatShareToSlera => 'Bagikan ke Obrolan Slera';

  @override
  String get chatShareToOther => 'Bagikan ke aplikasi lain';

  @override
  String get chatSharedToChat => 'Resep dibagikan ke obrolan';

  @override
  String get chatSendTo => 'Kirim ke...';

  @override
  String get chatAttach => 'Lampirkan';

  @override
  String get chatAttachPhoto => 'Foto';

  @override
  String get chatAttachRecipe => 'Resep';

  @override
  String get chatPhotoMessage => 'Foto';

  @override
  String get chatChooseRecipeToSend => 'Pilih resep untuk dikirim';

  @override
  String get chatCopyMessage => 'Salin';

  @override
  String get chatDeleteMessage => 'Hapus';

  @override
  String get chatMessageCopied => 'Pesan disalin.';

  @override
  String get chatImageSendFailed => 'Foto tidak bisa dikirim.';

  @override
  String get chatRecipeSendSoon => 'Berbagi resep perlu pilihan resep berikutnya.';

  @override
  String get chatNewGroup => 'Grup Baru';

  @override
  String get chatGroupChat => 'Obrolan Grup';

  @override
  String get chatUnpinChat => 'Lepas Sematan';

  @override
  String get chatPinToTop => 'Sematkan ke Atas';

  @override
  String get chatUnmuteNotifications => 'Bunyikan Notifikasi';

  @override
  String get chatMuteNotifications => 'Bisukan Notifikasi';

  @override
  String get chatMarkAsRead => 'Tandai Telah Dibaca';

  @override
  String get chatClearHistory => 'Hapus Riwayat';

  @override
  String get chatClearHistoryConfirm => 'Apakah Anda yakin ingin menghapus riwayat obrolan? Semua pesan dan media bersama akan dihapus.';

  @override
  String get chatDeleteChat => 'Hapus Obrolan';

  @override
  String get chatDeleteChatConfirm => 'Apakah Anda yakin ingin menghapus percakapan obrolan ini?';

  @override
  String get chatTyping => 'sedang mengetik...';

  @override
  String chatMembersCount(int count) {
    return '$count anggota';
  }

  @override
  String get chatSearchInChat => 'Cari di Obrolan';

  @override
  String get chatAudioCall => 'Panggilan Suara';

  @override
  String get chatVideoCall => 'Panggilan Video';

  @override
  String get chatDetails => 'Detail Obrolan';

  @override
  String get chatSearchConversationHint => 'Cari dalam percakapan...';

  @override
  String get chatPinnedMessage => 'Pesan Tersemat';

  @override
  String get chatUnpin => 'Lepas Sematan';

  @override
  String get chatPin => 'Sematkan';

  @override
  String get chatStar => 'Bintang';

  @override
  String get chatUnstar => 'Hapus Bintang';

  @override
  String get chatReply => 'Balas';

  @override
  String get chatEdit => 'Edit';

  @override
  String get chatCall => 'Panggilan';

  @override
  String get chatVideo => 'Video';

  @override
  String get chatMute => 'Bisukan';

  @override
  String get chatMuted => 'Dibisukan';

  @override
  String chatTabMedia(int count) {
    return 'Media ($count)';
  }

  @override
  String chatTabRecipes(int count) {
    return 'Resep ($count)';
  }

  @override
  String chatTabAudio(int count) {
    return 'Audio ($count)';
  }

  @override
  String chatTabLinks(int count) {
    return 'Tautan ($count)';
  }

  @override
  String chatTabStarred(int count) {
    return 'Berbintang ($count)';
  }

  @override
  String get chatNoSharedMedia => 'Belum ada media bersama';

  @override
  String get chatNoSharedRecipes => 'Belum ada resep bersama';

  @override
  String get chatNoSharedAudio => 'Belum ada pesan suara';

  @override
  String get chatNoSharedLinks => 'Belum ada tautan bersama';

  @override
  String get chatNoStarredMessages => 'Belum ada pesan berbintang';

  @override
  String get chatCalling => 'Memanggil...';

  @override
  String get chatCallConnected => 'Terhubung';

  @override
  String get chatCallEnded => 'Panggilan Berakhir';

  @override
  String get chatSpeaker => 'Speaker';

  @override
  String get chatEndCall => 'Akhiri Panggilan';

  @override
  String get chatCamera => 'Kamera';

  @override
  String get callAnswer => 'Terima';

  @override
  String get callDecline => 'Tolak';

  @override
  String get callMute => 'Bisukan';

  @override
  String get callUnmute => 'Bunyikan';

  @override
  String get callSpeaker => 'Speaker';

  @override
  String get callEarpiece => 'Speaker Dalam';

  @override
  String get callFlipCamera => 'Putar';

  @override
  String get callMinimize => 'Minimalkan';

  @override
  String get callIncomingAudio => 'Panggilan audio masuk...';

  @override
  String get callIncomingVideo => 'Panggilan video masuk...';

  @override
  String get callIncoming => 'Panggilan masuk...';

  @override
  String get callGroupAudio => 'Panggilan Audio Grup';

  @override
  String get callGroupVideo => 'Panggilan Video Grup';

  @override
  String callParticipantsConnected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count peserta terhubung',
      one: '1 peserta terhubung',
    );
    return '$_temp0';
  }

  @override
  String get callAlreadyActive => 'Anda sedang dalam panggilan lain.';

  @override
  String get callMissed => 'Panggilan Tak Terjawab';

  @override
  String get callDeclined => 'Panggilan Ditolak';

  @override
  String get callEnded => 'Panggilan Berakhir';

  @override
  String get callBack => 'Panggil Balik';

  @override
  String callDuration(String duration) {
    return 'Durasi: $duration';
  }

  @override
  String get chatGroupName => 'Nama Grup';

  @override
  String get chatGroupNameHint => 'cth. Klub Memasak Akhir Pekan';

  @override
  String get chatSelectParticipants => 'Pilih Peserta';

  @override
  String get chatCreateGroup => 'Buat Grup';

  @override
  String get chatCreatePoll => 'Buat Polling';

  @override
  String get chatPollQuestionHint => 'Ajukan pertanyaan...';

  @override
  String chatPollOption(int number) {
    return 'Pilihan $number';
  }

  @override
  String get chatPollAddOption => 'Tambah Pilihan';

  @override
  String get chatPollMultipleAnswers => 'Izinkan beberapa pilihan';

  @override
  String get chatShareLocation => 'Bagikan Lokasi';

  @override
  String get chatCurrentLocation => 'Lokasi Saat Ini';

  @override
  String get chatSearchLocationHint => 'Cari kota, tempat, atau alamat...';

  @override
  String get chatLocationNoGpsHint => 'GPS nonaktif. Geser peta atau cari untuk memilih lokasi.';

  @override
  String get chatLocationSearching => 'Mencari lokasi...';

  @override
  String get chatLocationNoResults => 'Lokasi tidak ditemukan';

  @override
  String get chatLocationPinName => 'Nama Lokasi';

  @override
  String get chatLocationAddress => 'Alamat';

  @override
  String get chatLocatingGps => 'Mencari koordinat GPS...';

  @override
  String get chatZoomIn => 'Perbesar';

  @override
  String get chatZoomOut => 'Perkecil';

  @override
  String get chatPhotosAndVideos => 'Foto & Video';

  @override
  String get chatLocation => 'Lokasi';

  @override
  String get chatPoll => 'Polling';

  @override
  String get chatBiteVideo => 'Video Bite';

  @override
  String get chatWatchBite => 'Tonton Bite';

  @override
  String get chatCookingSessionLive => 'Sesi Memasak Langsung';

  @override
  String get chatJoinCooking => 'Gabung Memasak';

  @override
  String get chatSharedPantryItem => 'Bahan Dapur Bersama';

  @override
  String get chatSharedShoppingList => 'Daftar Belanja Bersama';

  @override
  String get chatChecklist => 'Daftar Tugas';

  @override
  String get chatCreateChecklist => 'Buat Daftar Tugas';

  @override
  String get chatChecklistTitleHint => 'Judul daftar tugas (contoh: Persiapan Makan Malam)';

  @override
  String get chatChecklistAddItem => 'Tambah Tugas';

  @override
  String get chatChecklistShare => 'Bagikan Daftar Tugas';

  @override
  String chatChecklistCompletedCount(int completed, int total) {
    return '$completed dari $total selesai';
  }

  @override
  String get chatChecklistAllCompleted => 'Semua tugas selesai!';

  @override
  String get chatChecklistTaskHint => 'Item tugas';

  @override
  String chatShoppingShareAll(int count) {
    return 'Bagikan Semua ($count item)';
  }

  @override
  String chatImportedShoppingList(int count) {
    return '$count item berhasil ditambahkan ke daftar belanja';
  }

  @override
  String chatItemsCount(int count) {
    return '$count item';
  }

  @override
  String chatMoreItemsCount(int count) {
    return '+$count item lainnya';
  }

  @override
  String chatEstTotal(String total) {
    return 'Perkiraan Total: $total';
  }

  @override
  String get chatAddToPantry => '+ Dapur';

  @override
  String get chatAddToShopping => '+ Daftar Belanja';

  @override
  String get chatVote => 'Pilih';

  @override
  String chatVotesCount(int count) {
    return '$count suara';
  }

  @override
  String get chatSlideToCancel => 'Geser untuk batalkan';

  @override
  String get chatReleaseToSend => 'Lepas untuk kirim';

  @override
  String get chatCrop => 'Pangkas';

  @override
  String get chatDraw => 'Gambar';

  @override
  String get chatText => 'Teks';

  @override
  String get chatFilters => 'Filter';

  @override
  String get chatTrimVideo => 'Potong Video';

  @override
  String chatStepsCount(int count) {
    return '$count langkah';
  }

  @override
  String get chatEmptyShoppingList => 'Daftar belanja Anda kosong.';

  @override
  String get chatRecordVoiceNote => 'Rekam Pesan Suara';

  @override
  String get unknownUser => 'Tidak diketahui';

  @override
  String deleteSelectedItemsConfirmation(Object count) {
    return 'Hapus $count item?';
  }

  @override
  String get storageErrorEmptyRecipeImage => 'Tidak bisa mengunggah gambar resep: filePath kosong';

  @override
  String get storageErrorEmptyAvatar => 'Tidak bisa mengunggah avatar: filePath kosong';

  @override
  String get storageErrorEmptyChatImage => 'Tidak bisa mengunggah gambar chat: filePath kosong';

  @override
  String get aiErrorEmptyTranslation => 'Respons terjemahan dari Gemini kosong';

  @override
  String get aiErrorEmptyAdaptation => 'Respons adaptasi dari Gemini kosong';

  @override
  String get aiErrorEmptyResponse => 'Respons AI kosong';

  @override
  String get recipeNotFound => 'Resep tidak ditemukan';

  @override
  String get shelfLocationHint => 'cth. Rak A, Laci Atas';

  @override
  String get newest => 'Terbaru';

  @override
  String get popular => 'Populer';

  @override
  String get clearRating => 'Hapus Rating';

  @override
  String ratingSaveFailed(Object error) {
    return 'Rating gagal disimpan: $error';
  }

  @override
  String get noRatingsYet => 'Belum ada rating.';

  @override
  String translationFailed(Object error) {
    return 'Terjemahan gagal: $error';
  }

  @override
  String adaptationFailed(Object error) {
    return 'Adaptasi gagal: $error';
  }

  @override
  String switchedToVariation(Object name) {
    return 'Beralih ke $name';
  }

  @override
  String get aiVariationActive => 'Variasi AI Aktif';

  @override
  String replyingToName(Object name) {
    return 'Membalas ke $name';
  }

  @override
  String get viewAll => 'Lihat Semua';

  @override
  String get noNotificationsYet => 'Belum ada notifikasi';

  @override
  String get noNotificationsYetMessage => 'Suka, komentar, pengikut baru, pembaruan chat, dan pengingat masak akan muncul di sini saat ada kabar baru.';

  @override
  String get clearAllNotificationsTitle => 'Hapus semua notifikasi?';

  @override
  String get clearAllNotificationsBody => 'Tindakan ini tidak bisa dibatalkan.';

  @override
  String get clearAll => 'Hapus Semua';

  @override
  String get markAllNotificationsRead => 'Tandai semua sudah dibaca';

  @override
  String get loadingImportStatus => 'Memuat status impor...';

  @override
  String get original => 'Asli';

  @override
  String get backToOriginalRecipeContent => 'Kembali ke konten resep asli.';

  @override
  String get generateNewWithAi => 'Buat Baru dengan AI';

  @override
  String get review => 'ulasan';

  @override
  String get reviews => 'ulasan';

  @override
  String get cookRatings => 'Rating Masak';

  @override
  String get cachedVariations => 'Variasi Tersimpan';

  @override
  String get noVariationsYet => 'Belum ada variasi';

  @override
  String get noVariationsYetSubtitle => 'Gunakan AI untuk membuat versi kustom resep ini!';

  @override
  String get variationPeanutFree => 'Bebas kacang tanah';

  @override
  String get variationSeafoodFree => 'Bebas makanan laut';

  @override
  String get variationEggFree => 'Bebas telur';

  @override
  String get variationPorkFree => 'Bebas babi';

  @override
  String get variationAlcoholFree => 'Bebas alkohol';

  @override
  String get variationFaster => 'Lebih cepat';

  @override
  String get variationBeginnerFriendly => 'Ramah pemula';

  @override
  String get variationKidFriendly => 'Ramah anak';

  @override
  String get variationUseLeftovers => 'Pakai sisa bahan';

  @override
  String get variationPantryFriendly => 'Cocok stok dapur';

  @override
  String get variationAirFryer => 'Air fryer';

  @override
  String get variationRiceCooker => 'Rice cooker';

  @override
  String get variationOvenFree => 'Tanpa oven';

  @override
  String get variationNoBlender => 'Tanpa blender';

  @override
  String get variationForOne => 'Untuk satu orang';

  @override
  String get variationFamilySize => 'Porsi keluarga';

  @override
  String get variationLocalPantrySwap => 'Bahan lokal';

  @override
  String variationCuisineStyle(Object cuisine) {
    return 'Gaya $cuisine';
  }

  @override
  String variationGoalDietary(Object label) {
    return 'Adaptasikan resep ini untuk $label sambil mempertahankan identitas hidangannya.';
  }

  @override
  String variationGoalFreeFrom(Object label) {
    return 'Adaptasikan resep ini agar $label sambil mempertahankan identitas hidangannya.';
  }

  @override
  String variationGoalEquipment(Object label) {
    return 'Adaptasikan resep ini untuk memasak dengan $label sambil mempertahankan identitas hidangannya.';
  }

  @override
  String variationGoalHousehold(Object label) {
    return 'Adaptasikan resep ini untuk $label sambil mempertahankan identitas hidangannya.';
  }

  @override
  String variationGoalCuisine(Object label) {
    return 'Adaptasikan resep ini menjadi versi $label sambil mempertahankan identitas hidangannya.';
  }

  @override
  String variationGoalLocalPantry(Object region) {
    return 'Adaptasikan resep ini untuk bahan lokal di $region sambil mempertahankan identitas hidangannya.';
  }

  @override
  String variationGoalGeneral(Object label) {
    return 'Adaptasikan resep ini agar $label sambil mempertahankan identitas hidangannya.';
  }

  @override
  String get variationGoalPersonalizedProfile => 'Personalisasi resep ini berdasarkan profil makan dan preferensi dapur saya.';

  @override
  String variationGoalReplaceUnsafeIngredient(Object ingredient, Object restriction) {
    return 'Buat resep ini aman untuk $restriction dengan mengganti $ingredient.';
  }

  @override
  String get variationGenerationStarted => 'Membuat variasi...';

  @override
  String variationGenerationFinished(Object title) {
    return '$title selesai dibuat';
  }

  @override
  String get noIngredientAlternativesFound => 'Belum ada alternatif spesifik.';

  @override
  String get newMessage => 'Pesan Baru';

  @override
  String get recipeParsingFinished => 'Penguraian Resep Selesai';

  @override
  String recipeParsingFinishedBody(Object title) {
    return 'Resep Anda \'$title\' telah berhasil diurai dan siap untuk ditinjau.';
  }

  @override
  String youHaveCookedThisRecipe(Object count) {
    return 'Anda telah memasak resep ini sebanyak $count kali';
  }

  @override
  String failedToSaveRating(Object error) {
    return 'Gagal menyimpan rating: $error';
  }

  @override
  String get videoParsingFailed => 'Link resep video belum didukung. Coba URL halaman resep.';

  @override
  String get parsingVideoReceipt => 'Menganalisis video memasak dengan Magic AI...';

  @override
  String get videoInputTitle => 'Link Video Memasak';

  @override
  String get startConversationAboutRecipe => 'Mulai percakapan tentang resep ini!';

  @override
  String get scanBarcode => 'Pindai Barcode';

  @override
  String get scanReceipt => 'Pindai Struk';

  @override
  String lookingUpProduct(Object barcode) {
    return 'Mencari produk: $barcode...';
  }

  @override
  String get analyzingReceiptWithAi => 'Menganalisis struk dengan AI...';

  @override
  String get receiptStageOptimizing => 'Menyiapkan foto struk...';

  @override
  String get receiptStageCharging => 'Memeriksa Slera Sparks...';

  @override
  String get receiptStageReading => 'Membaca baris struk yang terlihat...';

  @override
  String get receiptStageReviewing => 'Meninjau item yang terbaca...';

  @override
  String get receiptStageAdding => 'Menambahkan item dari struk...';

  @override
  String receiptItemsAdded(Object count) {
    return '$count item belanja ditambahkan dari struk.';
  }

  @override
  String get quickPlan => 'Rencana Cepat';

  @override
  String get scheduleMeal => 'Jadwalkan Makan';

  @override
  String get mealTime => 'Waktu Makan';

  @override
  String get planLeftovers => 'Rencana Sisa Makanan';

  @override
  String get leftoverServingsLabel => 'Porsi Sisa';

  @override
  String get savePlan => 'Simpan Rencana';

  @override
  String get notificationPreferences => 'Preferensi Notifikasi';

  @override
  String get notificationRecommendations => 'Rekomendasi Resep';

  @override
  String get notificationRecommendationsSubtitle => 'Dapatkan saran dan rekomendasi resep yang dipersonalisasi.';

  @override
  String get notificationPantry => 'Pengingat Stok Dapur';

  @override
  String get notificationPantrySubtitle => 'Dapatkan peringatan saat bahan di stok dapur Anda akan segera kedaluwarsa.';

  @override
  String get notificationSocial => 'Pembaruan Sosial';

  @override
  String get notificationSocialSubtitle => 'Dapatkan pemberitahuan tentang komentar, suka, dan pengikut.';

  @override
  String get notificationTimers => 'Timer Memasak';

  @override
  String get notificationTimersSubtitle => 'Dapatkan peringatan saat langkah memasak atau timer selesai.';

  @override
  String get receiptNoItemsFound => 'Item belanja tidak bisa dibaca dari struk ini. Coba foto yang lebih jelas atau tambahkan manual.';

  @override
  String receiptProcessingError(Object error) {
    return 'Pemindaian struk gagal: $error';
  }

  @override
  String get aiCreditsInsufficient => 'Slera Sparks tidak cukup untuk aksi ini.';

  @override
  String get aiCreditsDailyGuardrail => 'Batas Spark harian hari ini sudah tercapai. Coba lagi besok.';

  @override
  String get aiCreditsUnavailable => 'Slera Sparks sementara tidak tersedia. Coba lagi nanti.';

  @override
  String get aiCreditConfirmTitle => 'Gunakan Slera Sparks?';

  @override
  String aiCreditConfirmSummary(Object action, num cost) {
    return 'Slera memeriksa hasil tersimpan terlebih dahulu. Jika AI dibutuhkan untuk $action, aksi ini memakai $cost Spark.';
  }

  @override
  String get aiCreditConfirmTrustTitle => 'Sebelum Slera memakai Spark';

  @override
  String get aiCreditConfirmCacheNote => 'Hasil cache atau tersimpan dipakai lebih dulu.';

  @override
  String get aiCreditConfirmRefundNote => 'Generasi yang gagal otomatis dikembalikan.';

  @override
  String aiCreditConfirmCostLabel(num cost) {
    return '$cost Spark';
  }

  @override
  String aiCreditConfirmUse(num cost) {
    return 'Gunakan $cost Spark';
  }

  @override
  String get itemsAddedFromReceipt => 'Barang ditambahkan dari struk!';

  @override
  String get resolveMappingTitle => 'Selesaikan Pemetaan';

  @override
  String get productMappingTitle => 'Pemetaan Produk';

  @override
  String get shoppingMapToGenericIngredient => 'Petakan ke bahan umum';

  @override
  String get shoppingNeedsMapping => 'Perlu pemetaan';

  @override
  String resolveMappingMessage(Object name) {
    return 'Bantu Slera mengenali item merek ini. Petakan \"$name\" ke bahan dasar untuk mendaftarkannya secara global dan mengajukan poin untuk ditinjau.';
  }

  @override
  String get resolveMappingSuccess => 'Pemetaan dikirim. Poin kontribusi sedang menunggu validasi.';

  @override
  String resolveMappingError(Object error) {
    return 'Gagal memetakan produk: $error';
  }

  @override
  String get productNotFoundTryManual => 'Produk tidak ditemukan. Coba tambahkan manual.';

  @override
  String get contributePriceTooltip => 'Kontribusi harga untuk ditinjau';

  @override
  String get priceContributionTitle => 'Kontribusi Harga';

  @override
  String priceContributionHelp(Object name) {
    return 'Bantu komunitas dengan membagikan harga $name di wilayahmu.';
  }

  @override
  String priceContributionPriceLabel(Object currency) {
    return 'Harga ($currency)';
  }

  @override
  String get priceContributionPriceHint => 'cth. 15000';

  @override
  String priceContributionUnitLabel(Object unit) {
    return 'per $unit';
  }

  @override
  String get priceContributionStoreLabel => 'Nama Toko (Opsional)';

  @override
  String get priceContributionStoreHint => 'cth. Indomaret, Superindo';

  @override
  String get priceContributionStoreTypeLabel => 'Jenis toko';

  @override
  String get priceContributionStoreTypeUnknown => 'Belum yakin';

  @override
  String get priceContributionStoreTypeTraditionalMarket => 'Pasar tradisional';

  @override
  String get priceContributionStoreTypeSupermarket => 'Supermarket';

  @override
  String get priceContributionStoreTypeSpecialty => 'Toko khusus';

  @override
  String get priceContributionStoreTypeOnline => 'Belanja online';

  @override
  String get priceContributionStoreTypeWholesale => 'Grosir';

  @override
  String get priceContributionSubmit => 'Kirim untuk Ditinjau';

  @override
  String get priceContributionThanksPending => 'Terima kasih. Poin kontribusi sedang menunggu validasi.';

  @override
  String priceContributionError(Object error) {
    return 'Kontribusi harga gagal: $error';
  }

  @override
  String get storeWritingFormatDetected => 'Format Penulisan Toko Terdeteksi';

  @override
  String get confirmStoreFormat => 'Konfirmasi Format Toko';

  @override
  String get confirmStoreFormatSubtitle => 'Menyimpan format struk ini membantu Slera mengenali produk ini secara otomatis untuk semua pengguna.';

  @override
  String get storeChainLabel => 'Jaringan Toko';

  @override
  String get suggestedSkuMatch => 'Rekomendasi Produk';

  @override
  String get confirmAndSavePrice => 'Konfirmasi & Simpan Harga';

  @override
  String get storeFormatSavedSuccess => 'Format penulisan toko dan data harga berhasil disimpan ke kecerdasan Slera!';

  @override
  String get newStoreFormatBadge => 'Format Baru';

  @override
  String get totalEstimatedCost => 'Total Perkiraan Biaya:';

  @override
  String get recipeCostAiEstimated => 'Perkiraan AI untuk wilayahmu';

  @override
  String recipeCostBasedOnHistory(Object count) {
    return 'Berdasarkan riwayatmu ($count bahan)';
  }

  @override
  String get recipeCostLoadError => 'Perkiraan biaya resep belum bisa dimuat. Kamu bisa mengisi harga bahan secara manual lewat ikon label di samping bahan.';

  @override
  String recipeCostPerServing(Object amount) {
    return '$amount / porsi';
  }

  @override
  String get recipeCostSourcePantry => 'Harga stok dapur lokal';

  @override
  String get recipeCostSourceManual => 'Harga belanja manual';

  @override
  String get recipeCostSourceLocalIndex => 'Harga lokal';

  @override
  String get recipeCostSourceRegionalIndex => 'Harga regional';

  @override
  String get recipeCostSourceGeneratedNational => 'Estimasi nasional AI';

  @override
  String get recipeCostSourceMixed => 'Sumber harga campuran';

  @override
  String recipeCostTrustLine(Object confidencePercent, Object missingCount, Object pricedCount, Object scope) {
    return '$pricedCount punya harga · $missingCount belum ada · $scope · keyakinan $confidencePercent%';
  }

  @override
  String recipeCostMissingPrices(Object count) {
    return '$count harga bahan belum ada';
  }

  @override
  String recipeCostGenerateCreditHint(num cost) {
    return 'Memakai $cost Spark untuk estimasi nasional';
  }

  @override
  String get recipeCostGenerateMissing => 'Estimasi harga yang belum ada';

  @override
  String get recipeCostGeneratingMissing => 'Sedang mengestimasi harga...';

  @override
  String recipeCostGeneratedMissing(Object count) {
    return '$count harga bahan berhasil diestimasi';
  }

  @override
  String get recipeCostNoGeneratedPrices => 'Belum ada harga baru yang bisa diestimasi. Isi harga lokal manual atau coba lagi nanti.';

  @override
  String addedProductToPantry(Object name) {
    return '$name ditambahkan ke stok dapur';
  }

  @override
  String get householdSettings => 'Pengaturan Rumah Tangga';

  @override
  String get householdName => 'Nama Rumah Tangga';

  @override
  String get members => 'Anggota';

  @override
  String get inviteMember => 'Undang Anggota';

  @override
  String get inviteHint => 'Masukkan ID pengguna atau email';

  @override
  String get invite => 'Undang';

  @override
  String get memberAdded => 'Anggota ditambahkan!';

  @override
  String householdMemberLimitReached(Object count) {
    return 'Paketmu saat ini mendukung hingga $count akun di dapur ini.';
  }

  @override
  String get owner => 'Pemilik';

  @override
  String get leaveHousehold => 'Keluar dari Rumah Tangga';

  @override
  String get leaveHouseholdConfirmTitle => 'Keluar dari rumah tangga ini?';

  @override
  String get leaveHouseholdConfirmMessage => 'Kamu akan kembali ke dapur pribadimu.';

  @override
  String get leaveHouseholdSuccess => 'Berhasil keluar dari rumah tangga';

  @override
  String get renameHousehold => 'Ubah Nama Dapur';

  @override
  String get renameHouseholdHint => 'Masukkan nama dapur';

  @override
  String get renameHouseholdSuccess => 'Nama dapur berhasil diubah';

  @override
  String get joinHousehold => 'Gabung ke Dapur';

  @override
  String get joinHouseholdCodeHint => 'Masukkan kode rumah tangga';

  @override
  String get joinHouseholdSuccess => 'Berhasil bergabung ke dapur!';

  @override
  String get pendingInvitations => 'Undangan Tertunda';

  @override
  String invitedBy(String name) {
    return 'Diundang oleh $name';
  }

  @override
  String get acceptInvite => 'Terima';

  @override
  String get declineInvite => 'Tolak';

  @override
  String get cancelInvite => 'Batal';

  @override
  String get inviteSent => 'Undangan terkirim!';

  @override
  String inviteAccepted(String name) {
    return 'Berhasil bergabung dengan $name!';
  }

  @override
  String get inviteDeclined => 'Undangan ditolak';

  @override
  String get inviteCancelled => 'Undangan dibatalkan';

  @override
  String get kitchenInviteBannerTitle => 'Undangan Dapur';

  @override
  String kitchenInviteBannerBody(String name, String household) {
    return '$name mengundangmu bergabung ke \"$household\"';
  }

  @override
  String get alreadyMember => 'Pengguna sudah menjadi anggota';

  @override
  String get switchKitchen => 'Ganti Dapur';

  @override
  String get yourKitchens => 'Dapur Anda';

  @override
  String get createKitchen => 'Buat Dapur Baru';

  @override
  String get createKitchenHint => 'Masukkan nama dapur (misal: Rumah Liburan)';

  @override
  String get createKitchenSuccess => 'Dapur baru berhasil dibuat!';

  @override
  String get deleteKitchen => 'Hapus Dapur';

  @override
  String get deleteKitchenConfirmTitle => 'Hapus Dapur Ini?';

  @override
  String get deleteKitchenConfirmBody => 'Tindakan ini akan menghapus dapur ini dan inventarisnya secara permanen. Tindakan tidak dapat dibatalkan.';

  @override
  String get deleteKitchenSuccess => 'Dapur berhasil dihapus';

  @override
  String get cannotDeleteSoleKitchen => 'Anda tidak dapat menghapus satu-satunya dapur Anda';

  @override
  String get multiKitchenProTitle => 'Kelola Banyak Dapur';

  @override
  String get multiKitchenProDescription => 'Pengguna Pro dapat mengelola hingga 2 dapur berbeda dengan pantri terpisah sembari berbagi kuota kredit AI.';

  @override
  String get upgradeToPro => 'Tingkatkan ke Pro';

  @override
  String get activeKitchen => 'Aktif';

  @override
  String get kitchenLimitReached => 'Batas jumlah dapur telah tercapai untuk paket Anda';

  @override
  String get cameraPermissionRequired => 'Akses Kamera Diperlukan';

  @override
  String get cameraPermissionExplanation => 'Slera memerlukan akses kamera untuk memindai barcode produk dan struk belanja. Silakan aktifkan di pengaturan perangkat Anda untuk melanjutkan.';

  @override
  String get openSettings => 'Buka Pengaturan';

  @override
  String get grantPermission => 'Berikan Izin';

  @override
  String get cameraNoAvailableDescription => 'Perangkat kamera tidak ditemukan pada ponsel ini.';

  @override
  String cameraErrorOccurred(Object error) {
    return 'Gagal memulai kamera: $error';
  }

  @override
  String get barcodeScannerInstructions => 'Posisikan barcode di dalam bingkai untuk memindai';

  @override
  String get reportContent => 'Laporkan Konten';

  @override
  String get reportReasonSpam => 'Spam';

  @override
  String get reportReasonInappropriate => 'Konten Tidak Pantas';

  @override
  String get reportReasonHarassment => 'Pelecehan';

  @override
  String get reportReasonHateSpeech => 'Ujaran Kebencian';

  @override
  String get reportReasonFalseInfo => 'Informasi Palsu';

  @override
  String get reportReasonOther => 'Lainnya';

  @override
  String get reportReasonPrompt => 'Mengapa Anda melaporkan ini?';

  @override
  String get reportDetailsHint => 'Silakan berikan detail lebih lanjut...';

  @override
  String get reportSubmit => 'Kirim Laporan';

  @override
  String get reportThankYou => 'Terima kasih telah melaporkan. Kami akan segera meninjaunya.';

  @override
  String get blockUser => 'Blokir Pengguna';

  @override
  String get userBlocked => 'Pengguna diblokir';

  @override
  String get unblockUser => 'Buka Blokir Pengguna';

  @override
  String get userUnblocked => 'Pengguna dibuka blokirnya';

  @override
  String get reportRecipe => 'Laporkan Resep';

  @override
  String get reportUser => 'Laporkan Pengguna';

  @override
  String get deleteComment => 'Hapus Komentar';

  @override
  String get deleteCommentConfirmation => 'Apakah Anda yakin ingin menghapus komentar Anda?';

  @override
  String get deleteRating => 'Hapus Rating';

  @override
  String get deleteRatingConfirmation => 'Apakah Anda yakin ingin menghapus rating Anda?';

  @override
  String get aiCreditMeterTitle => 'Slera Sparks';

  @override
  String get aiCreditMeterSubtitle => 'Sparks bulanan, batas harian, dan pemakaian dapur bersama.';

  @override
  String get subscriptionFree => 'Free';

  @override
  String get subscriptionPlus => 'Plus';

  @override
  String get subscriptionPro => 'Pro';

  @override
  String get userTierBadgePlus => 'Plus terverifikasi';

  @override
  String get userTierBadgePro => 'Pro terverifikasi';

  @override
  String subscriptionTierLabel(Object tier) {
    return 'Paket $tier';
  }

  @override
  String get aiCreditEstimated => 'Perkiraan';

  @override
  String aiCreditMonthlyRemaining(Object remaining, Object total) {
    return '$remaining dari $total Sparks bulanan tersisa';
  }

  @override
  String aiCreditDailyRemaining(Object remaining, Object total) {
    return '$remaining dari $total batas harian tersisa';
  }

  @override
  String aiCreditResetDate(Object date) {
    return 'Sparks bulanan reset pada $date.';
  }

  @override
  String get aiCreditResetUtcNote => 'Slera mengikuti waktu reset backend UTC; waktu di atas ditampilkan sesuai zona waktumu.';

  @override
  String get aiCreditPooled => 'Sparks Plus dan Pro dipakai bersama dalam dapur bersama.';

  @override
  String get aiCreditSolo => 'Sparks hanya untuk akun ini.';

  @override
  String get aiCreditCostsTitle => 'Pemakaian Spark umum';

  @override
  String aiCreditCostSummary(num basicCost, num videoCost) {
    return 'Tautan web Schema.org dan cadangan memakai 0 Spark. Teks, web non-terstruktur, struk, adaptasi, dan estimasi harga memakai $basicCost Spark. Impor video memakai $videoCost Spark.';
  }

  @override
  String get aiCreditUpgradeCta => 'Lihat opsi paket';

  @override
  String get aiCreditUsageUnavailable => 'Pemakaian Spark belum bisa dimuat saat ini.';

  @override
  String get billingProviderNotConfigured => 'Harga lokal akan tampil setelah produk App Store dan Play Store tersambung.';

  @override
  String get rewardsTitle => 'Slera Points';

  @override
  String get rewardsSubtitle => 'Poin kontribusi tetap pending sampai kiriman divalidasi.';

  @override
  String rewardPendingPoints(Object points) {
    return '$points poin pending';
  }

  @override
  String rewardAcceptedPoints(Object points) {
    return '$points poin diterima';
  }

  @override
  String rewardRejectedSubmissions(Object count) {
    return '$count kiriman ditolak';
  }

  @override
  String rewardTrustLevel(Object level) {
    return 'Level kepercayaan: $level';
  }

  @override
  String get rewardTrustNew => 'Kontributor baru';

  @override
  String get rewardTrustGrowing => 'Kontributor berkembang';

  @override
  String get rewardTrustTrusted => 'Kontributor tepercaya';

  @override
  String get rewardRedemptionTitle => 'Penukaran';

  @override
  String get rewardRedemptionBody => 'Poin diterima bisa ditukar menjadi bonus Slera Sparks setelah validasi dan anti-abuse aktif.';

  @override
  String rewardMonthlyCap(Object cap, Object used) {
    return '$used dari $cap poin reward bulanan dihitung';
  }

  @override
  String get rewardNoEventsYet => 'Kirim kontribusi harga atau pemetaan produk untuk mulai mendapat poin pending.';

  @override
  String get rewardLoadError => 'Aktivitas reward belum bisa dimuat saat ini.';

  @override
  String get noIngredientsSeededYet => 'Belum ada bahan yang disiapkan.';

  @override
  String get recipeVideoUrl => 'URL video resep';

  @override
  String get addVideo => 'Tambah video';

  @override
  String get videoLink => 'Link';

  @override
  String get videoFile => 'File';

  @override
  String get videoUrlHint => 'misal: https://...';

  @override
  String get pickFromGallery => 'Pilih dari Galeri';

  @override
  String get addVideoLink => 'Tambah Link Video';

  @override
  String get you => 'Anda';

  @override
  String get chatMessageNotFound => 'Pesan tidak ditemukan';

  @override
  String get landingStepCaptureTitle => '1. Tangkap & Impor';

  @override
  String get landingStepCaptureDesc => 'Tempel tautan resep atau teks apa pun. AI mengurai bahan, langkah, serta biaya belanja secara instan.';

  @override
  String get landingStepPantryTitle => '2. Pantau Dapur';

  @override
  String get landingStepPantryDesc => 'Pantau persediaan bahan di rumah Anda. Kurangi limbah dapur dan masak dengan bahan yang tersedia.';

  @override
  String get landingStepShoppingTitle => '3. Daftar Belanja Otomatis';

  @override
  String get landingStepShoppingDesc => 'Susun daftar belanja pintar secara otomatis berdasarkan kekurangan antara resep dan dapur Anda.';

  @override
  String get landingStepCookingTitle => '4. Memasak Bebas Genggam';

  @override
  String get landingStepCookingDesc => 'Ikuti panduan langkah demi langkah praktis dengan perintah suara tanpa menyentuh layar gawai Anda.';

  @override
  String get landingTryImportBtn => 'Impor dengan AI';

  @override
  String get landingMockUrlPlaceholder => 'https://recipe-blog.com/resep-ramen';

  @override
  String get landingParsedResultTitle => 'Ramen Bawang Pedas';

  @override
  String get landingPantryGarlic => 'Bawang Putih';

  @override
  String get landingPantryEgg => 'Telur';

  @override
  String get landingPantryNoodles => 'Mi';

  @override
  String get landingShopEgg => 'Telur';

  @override
  String get landingShopSpringOnion => 'Daun Bawang';

  @override
  String landingShopBudgetSummary(String total) {
    return 'Total Anggaran: $total';
  }

  @override
  String get landingCookVoiceStatus => 'Mendengarkan... Coba ucapkan \'Langkah berikutnya\'';

  @override
  String get landingCookStepText => 'Langkah 2: Rebus mi ramen selama 3 menit sampai al dente.';

  @override
  String get landingCookNextCommand => 'Langkah Selanjutnya';

  @override
  String get landingCookPrevCommand => 'Langkah Sebelumnya';

  @override
  String get landingMockScraperPreview => 'Pratinjau Pengurai AI';

  @override
  String get landingMockCabinetInventory => 'Stok Lemari Dapur';

  @override
  String landingMockAiEstimate(String amount) {
    return 'Estimasi Nasional AI: $amount';
  }

  @override
  String landingMockPurchasedCount(String progress) {
    return '$progress dibeli';
  }

  @override
  String get landingCookStep1 => 'Langkah 1: Siapkan bahan (cincang bawang putih, rebus telur setengah matang).';

  @override
  String get landingCookStep3 => 'Langkah 3: Rebus kuah ramen dengan bumbu dan bawang putih.';

  @override
  String get landingCookStep4 => 'Langkah 4: Sajikan ramen dengan topping telur dan daun bawang.';

  @override
  String get kitchenGlance => 'Kilasan Dapur';

  @override
  String get toBuy => 'Harus Dibeli';

  @override
  String get yourCookingPlan => 'Rencana Memasak Anda';

  @override
  String get foodReels => 'Slera Bites';

  @override
  String get recommendedRecipes => 'Rekomendasi Resep';

  @override
  String get seeMore => 'Lihat Semua';

  @override
  String get addMore => 'Tambah Rencana';

  @override
  String get cookNow => 'Mulai Masak';

  @override
  String get recipeOfTheMonth => 'Resep Bulan Ini';

  @override
  String get noMealsPlannedToday => 'Belum ada rencana makan hari ini.';

  @override
  String get noIngredientsInPantry => 'Pantry Anda kosong.';

  @override
  String get unscheduledShelf => 'Segera Dimasak / Tanpa Tanggal';

  @override
  String get todaySchedule => 'Jadwal Hari Ini';

  @override
  String get shoppingAddSheetTitle => 'Tambah ke daftar belanja';

  @override
  String get shoppingItemAdded => 'Ditambahkan ke daftar belanja';

  @override
  String get posts => 'Postingan';

  @override
  String get bites => 'Bites';

  @override
  String get uploadBite => 'Unggah Bite';

  @override
  String get searchBites => 'Cari bites berdasarkan kreator, takarir, atau kategori';

  @override
  String get searchSavedBites => 'Cari bites tersimpan...';

  @override
  String get searchCollections => 'Cari daftar...';

  @override
  String get noBitesFound => 'Bites Tidak Ditemukan';

  @override
  String noBitesFoundQuery(String query) {
    return 'Tidak ada video bites yang cocok dengan \"$query\".';
  }

  @override
  String get noBitesYet => 'Belum Ada Bites';

  @override
  String get noBitesYetMe => 'Rekam atau unggah bite memasak pertama Anda yang terhubung dengan resep terstruktur!';

  @override
  String get noBitesYetCreator => 'Kreator ini belum membagikan video bites.';

  @override
  String get noSavedBitesFound => 'Bites Tersimpan Tidak Ditemukan';

  @override
  String noSavedBitesFoundQuery(String query) {
    return 'Tidak ada bites tersimpan yang cocok dengan \"$query\".';
  }

  @override
  String get noSavedBites => 'Belum Ada Bites Tersimpan';

  @override
  String get noSavedBitesDesc => 'Video bites yang Anda simpan saat menonton akan muncul di sini.';

  @override
  String get newCollection => 'Daftar Baru';

  @override
  String get curateRecipesBites => 'Kurasi resep & bites';

  @override
  String get termsOfService => 'Ketentuan Layanan';

  @override
  String get logOut => 'Keluar';

  @override
  String get logOutConfirmation => 'Apakah Anda yakin ingin keluar dari Slera?';

  @override
  String get editImage => 'Edit Gambar';

  @override
  String get crop => 'Pangkas';

  @override
  String get freeCrop => 'Bebas';

  @override
  String get rotate => 'Putar';

  @override
  String get flipHorizontal => 'Balik Horizontal';

  @override
  String get flipVertical => 'Balik Vertikal';

  @override
  String get draw => 'Gambar';

  @override
  String get pen => 'Pena';

  @override
  String get pencil => 'Pensil';

  @override
  String get brush => 'Kuas';

  @override
  String get highlighter => 'Stabilo';

  @override
  String get addText => 'Tambah Teks';

  @override
  String get adjustments => 'Penyesuaian';

  @override
  String get exposure => 'Pencahayaan';

  @override
  String get contrast => 'Kontras';

  @override
  String get saturation => 'Saturasi';

  @override
  String get warmth => 'Suhu Warna';

  @override
  String get redo => 'Ulangi';

  @override
  String get reset => 'Atur Ulang';

  @override
  String get viewOnce => 'Sekali Lihat';

  @override
  String get timedMedia => 'Media Berjangka';

  @override
  String get voiceNotePreview => 'Pratinjau Pesan Suara';

  @override
  String get sendVoiceNote => 'Kirim Pesan Suara';

  @override
  String get discardRecording => 'Buang Rekaman';

  @override
  String get editAnnotate => 'Edit / Anotasi';

  @override
  String get openedMedia => 'Dibuka';

  @override
  String get viewOncePhoto => 'Foto (Sekali Lihat)';

  @override
  String get viewOnceVideo => 'Video (Sekali Lihat)';

  @override
  String get viewOnceVoice => 'Pesan Suara (Sekali Lihat)';

  @override
  String timedPhoto(int seconds) {
    return 'Foto (${seconds}d)';
  }

  @override
  String timedVideo(int seconds) {
    return 'Video (${seconds}d)';
  }

  @override
  String timedVoice(int seconds) {
    return 'Pesan Suara (${seconds}d)';
  }

  @override
  String get create => 'Buat';

  @override
  String get saved => 'Tersimpan';

  @override
  String get collections => 'Daftar';

  @override
  String get editPhoto => 'Edit / Anotasi Foto';

  @override
  String get nutrition => 'Nutrisi';

  @override
  String get nutritionFacts => 'Informasi Nilai Gizi';

  @override
  String get nutritionBreakdown => 'Rincian Nutrisi';

  @override
  String get calories => 'Kalori';

  @override
  String get protein => 'Protein';

  @override
  String get carbs => 'Karbohidrat';

  @override
  String get fat => 'Lemak';

  @override
  String get saturatedFat => 'Lemak Jenuh';

  @override
  String get fiber => 'Serat Pangan';

  @override
  String get sugar => 'Gula';

  @override
  String get sodium => 'Natrium';

  @override
  String get perServing => 'Per Porsi';

  @override
  String get totalRecipe => 'Total Resep';

  @override
  String get nutriScore => 'Nutri-Score';

  @override
  String get novaScore => 'Kelompok NOVA';

  @override
  String get openFoodFacts => 'OpenFoodFacts';

  @override
  String get openFoodFactsSearch => 'Cari di OpenFoodFacts';

  @override
  String get openFoodFactsSearchHint => 'Cari produk bahan makanan, camilan...';

  @override
  String get scannedProduct => 'Produk Dipindai';

  @override
  String get cookWithThis => 'Masak dengan Ini';

  @override
  String get recipesUsingThis => 'Cari Resep';

  @override
  String get allergenWarning => 'Peringatan Alergen';

  @override
  String containsAllergens(String allergens) {
    return 'Mengandung alergen yang cocok dengan profil Anda: $allergens';
  }

  @override
  String get noNutritionData => 'Data nutrisi tidak tersedia';

  @override
  String get highProtein => 'Tinggi Protein';

  @override
  String get lowCarb => 'Rendah Karbo';

  @override
  String get lowCalorie => 'Rendah Kalori';

  @override
  String get highFiber => 'Tinggi Serat';

  @override
  String get lowSodium => 'Rendah Natrium';

  @override
  String get ketoFriendly => 'Cocok untuk Keto';

  @override
  String get ultraProcessed => 'Olahan Ultra';

  @override
  String get processedFood => 'Makanan Olahan';

  @override
  String get unprocessedFood => 'Alami / Minim Olahan';

  @override
  String get lookupNutrition => 'Lihat Nutrisi';

  @override
  String get scanBarcodePrompt => 'Pindai barcode makanan untuk melihat nutrisi dan alergen';

  @override
  String get brand => 'Merek';

  @override
  String get ingredientsList => 'Bahan-bahan';

  @override
  String get ecoScore => 'Eco-Score';

  @override
  String get reposts => 'Posting Ulang';

  @override
  String get repost => 'Posting Ulang';

  @override
  String get reposted => 'Diposting Ulang';

  @override
  String get removeRepost => 'Hapus Posting Ulang';

  @override
  String repostedBy(String name) {
    return 'Diposting ulang oleh $name';
  }

  @override
  String get repostRecipeSuccess => 'Resep diposting ulang ke profil Anda';

  @override
  String get repostBiteSuccess => 'Bite diposting ulang ke profil Anda';

  @override
  String get repostRemoved => 'Posting ulang dihapus';

  @override
  String get noRepostsTitle => 'Belum Ada Postingan Ulang';

  @override
  String get noRepostsSelfSubtitle => 'Resep dan bite yang Anda posting ulang akan muncul di sini.';

  @override
  String noRepostsOtherSubtitle(String name) {
    return '$name belum memposting ulang apa pun.';
  }

  @override
  String get searchRecipes => 'Cari resep...';

  @override
  String get searchReposts => 'Cari postingan ulang...';

  @override
  String get searchSaved => 'Cari item tersimpan...';

  @override
  String get tabMedia => 'Media';

  @override
  String get tabDocs => 'Dokumen';

  @override
  String get tabLinks => 'Tautan';

  @override
  String get tabAudio => 'Audio';

  @override
  String get tabMisc => 'Lainnya';

  @override
  String chatTabDocs(int count) {
    return 'Dokumen ($count)';
  }

  @override
  String chatTabMisc(int count) {
    return 'Lainnya ($count)';
  }

  @override
  String get chatNoSharedDocs => 'Belum ada dokumen yang dibagikan';

  @override
  String get chatNoSharedMisc => 'Belum ada aktivitas yang dibagikan';

  @override
  String get publicCollections => 'Daftar Publik';

  @override
  String get noPublicCollectionsFound => 'Tidak ada koleksi publik yang ditemukan';

  @override
  String get all => 'Semua';

  @override
  String get filterRecipes => 'Filter Resep';

  @override
  String get filterDifficulty => 'Tingkat Kesulitan';

  @override
  String get filterAll => 'Semua';

  @override
  String get filterEasy => 'Mudah';

  @override
  String get filterMedium => 'Sedang';

  @override
  String get filterHard => 'Sulit';

  @override
  String get filterMaxCookingTime => 'Waktu Masak Maksimal';

  @override
  String get filterAnyTime => 'Kapan Saja';

  @override
  String get filterUnder15m => '< 15 mnt';

  @override
  String get filterUnder30m => '< 30 mnt';

  @override
  String get filterUnder60m => '< 60 mnt';

  @override
  String get filterPantryMatch => 'Kecocokan Bahan Dapur';

  @override
  String get filterAllRecipes => 'Semua Resep';

  @override
  String get filterMax2Missing => 'Maks. 2 Bahan Kurang';

  @override
  String get filterHideAllergens => 'Sembunyikan resep mengandung alergen saya';

  @override
  String get filterReset => 'Atur Ulang';

  @override
  String get filterApply => 'Terapkan Filter';

  @override
  String get activityStatsTitle => 'Statistik Aktivitas';

  @override
  String get activityStatsMonthSummary => 'Ringkasan Bulanan';

  @override
  String get activityStatsSpendingBreakdown => 'Rincian Pengeluaran';

  @override
  String get activityStatsCookingHistory => 'Riwayat Masak';

  @override
  String get activityStatsShoppingHistory => 'Riwayat Belanja';

  @override
  String get activityStatsNoData => 'Belum ada data aktivitas tercatat untuk bulan ini.';

  @override
  String get pantryPulseTitle => 'Cek Dapur Singkat';

  @override
  String pantryPulsePrompt(String item) {
    return 'Masih ada $item di dapur?';
  }

  @override
  String get pantryPulseStillHave => 'Masih Ada';

  @override
  String get pantryPulseLow => 'Tinggal Sedikit';

  @override
  String get pantryPulseDepleted => 'Sudah Habis';

  @override
  String get pantryPulseLater => 'Nanti';

  @override
  String get pantryPulseConfirmedToast => 'Stok dapur berhasil diperbarui!';

  @override
  String get pantryLeftoversShelfTitle => 'Siap Santap (Sisa Masakan)';

  @override
  String pantryLeftoversExpiresIn(int hours) {
    return 'Habiskan dlm $hours jam';
  }

  @override
  String get pantryLeftoversExpiresSoon => 'Habiskan hari ini!';

  @override
  String get pantryLeftoversEatOne => 'Santap 1 Porsi';

  @override
  String get pantryLeftoversEatAll => 'Habiskan Semua';

  @override
  String get pantryLeftoversDiscard => 'Buang';

  @override
  String pantryLeftoversRescuedToast(String servings) {
    return 'Bagus! Kamu menikmati $servings porsi masakan dan mencegah limbah makanan.';
  }

  @override
  String get cogsSimulatorTab => 'Margin & Laba';

  @override
  String get cogsIngredientsTab => 'Detail Biaya';

  @override
  String get cogsSimulatorTitle => 'Simulasi HPP & Margin Laba';

  @override
  String get sellingPricePerServing => 'Harga Jual / Porsi';

  @override
  String get foodCostPercentage => 'Food Cost';

  @override
  String get grossMargin => 'Margin Kotor';

  @override
  String get grossProfitPerServing => 'Laba / Porsi';

  @override
  String get batchGrossProfit => 'Total Laba Batch';

  @override
  String get healthyFoodCost => 'Margin Sehat (< 30%)';

  @override
  String get standardFoodCost => 'Standar (30-35%)';

  @override
  String get thinFoodCost => 'Margin Tipis (> 35%)';

  @override
  String get recommendedMenuPrice => 'Saran Harga Jual (Target 30%)';

  @override
  String get costDriversTitle => 'Bahan Penyumbang Biaya Terbesar (80/20)';

  @override
  String get marketRadarTitle => 'Radar Pasar Slera';

  @override
  String get marketRadarSubtitle => 'Indeks harga komoditas & inflasi pangan regional';

  @override
  String get trendRising => 'Naik';

  @override
  String get trendFalling => 'Turun';

  @override
  String get trendStable => 'Stabil';

  @override
  String get scalingPresetFamily => 'Keluarga (4)';

  @override
  String get scalingPresetGathering => 'Acara (10)';

  @override
  String get scalingPresetEvent => 'Arisan (25)';

  @override
  String get scalingPresetCatering => 'Katering (50)';

  @override
  String get scalingPresetBulk => 'Komersial (100)';

  @override
  String marketRadarCoverage(int covered, int total) {
    return '$covered dari $total bahan pokok terpantau';
  }

  @override
  String marketRadarTradVsSupermarket(String percent) {
    return 'Pasar tradisional ~$percent% lebih hemat dibanding supermarket di wilayahmu.';
  }

  @override
  String get exportQuotationTitle => 'Ringkasan Penawaran Katering';

  @override
  String get exportQuotationButton => 'Bagikan Penawaran';

  @override
  String get costOptimizationTitle => 'Optimasi Biaya';

  @override
  String get costOptimizationSubtitle => 'Turunkan HPP dengan substitusi bahan cerdas';

  @override
  String get copyQuotationText => 'Salin Ringkasan';

  @override
  String get quotationCopiedToast => 'Ringkasan penawaran tersalin ke papan klip!';

  @override
  String get readyToCookTitle => 'Siap Masak Hari Ini';

  @override
  String get readyToCookSubtitle => 'Masak langsung dari bahan yang ada di dapurmu';

  @override
  String get perfectPantryMatch => '100% Siap Masak';

  @override
  String missingItemsCount(int count) {
    return 'Kurang $count';
  }

  @override
  String zeroWasteRescueBadge(String ingredient) {
    return 'Selamatkan $ingredient';
  }

  @override
  String get addMissingToShopping => '+ Tambah Belanja';

  @override
  String get cookNowAction => 'Mulai Masak';

  @override
  String get emptyReadyToCook => 'Tambahkan bahan ke dapur untuk melihat resep yang bisa dimasak';

  @override
  String readyToCookShelfBadge(int count) {
    return '$count Resep';
  }

  @override
  String get pantryEconomyTitle => 'Ekonomi Pangan Dapur';

  @override
  String get pantryAssetValuation => 'Estimasi Nilai Stok';

  @override
  String pantryAssetItemsCount(int count) {
    return '$count bahan';
  }

  @override
  String get foodWasteRescuedValue => 'Uang Terselamatkan';

  @override
  String rescuedMealsCount(int count) {
    return '$count porsi terselamatkan';
  }

  @override
  String get staplesHealthTitle => 'Bahan Pokok Vital';

  @override
  String get stapleRice => 'Beras';

  @override
  String get stapleEggs => 'Telur';

  @override
  String get stapleCookingBase => 'Minyak & Bawang';

  @override
  String get stapleStatusSecure => 'Aman';

  @override
  String get stapleStatusLow => 'Menipis';

  @override
  String get stapleStatusEmpty => 'Habis';

  @override
  String get stapleAddToShopping => '+ Belanja';

  @override
  String stapleAddedToast(String name) {
    return '$name ditambahkan ke daftar belanja';
  }

  @override
  String get receiptInboxTitle => 'Struk Masuk';

  @override
  String receiptInboxBannerText(String channel, String storeName, int count) {
    return 'Struk baru dari $channel: $storeName ($count bahan)';
  }

  @override
  String get receiptInboxReviewAction => 'Review & Simpan';

  @override
  String get receiptInboxDismiss => 'Abaikan';

  @override
  String get receiptForwarderTitle => 'Forwarder WhatsApp & Telegram';

  @override
  String get receiptForwarderSubtitle => 'Teruskan struk belanja langsung tanpa membuka aplikasi';

  @override
  String receiptForwarderLinkCode(String code) {
    return 'Kode Tautan: $code';
  }

  @override
  String get receiptForwarderCopyCode => 'Salin Kode';

  @override
  String get receiptForwarderOpenWhatsApp => 'Buka WhatsApp';

  @override
  String get receiptForwarderOpenTelegram => 'Buka Telegram';

  @override
  String get receiptForwarderCodeCopied => 'Kode tautan disalin ke papan klip';

  @override
  String get receiptForwarderInstructions => 'Kirim foto atau file PDF struk belanja ke bot. Kirim \'PAIR <kode>\' terlebih dahulu untuk menghubungkan dapur.';

  @override
  String get cookingDepletionStatus => 'Sisa Bahan di Dapur';

  @override
  String get depletionStatusPlenty => 'Masih Ada';

  @override
  String get depletionStatusLow => 'Tinggal Dikit';

  @override
  String get depletionStatusEmpty => 'Habis';

  @override
  String depletionCalibratedToast(String name, String status) {
    return '$name diperbarui: $status';
  }

  @override
  String pulseProgressIndicator(int current, int total) {
    return '$current dari $total bahan perlu dicek';
  }

  @override
  String get sleraPremiumTitle => 'Slera Premium';

  @override
  String get sleraPlusTitle => 'Slera Plus';

  @override
  String get sleraPlusSubtitle => 'Untuk Memasak Rumahan';

  @override
  String get sleraProTitle => 'Slera Pro';

  @override
  String get sleraProSubtitle => 'Keluarga & Multi-Dapur';

  @override
  String billedYearly(String price) {
    return 'Ditagih $price/thn';
  }

  @override
  String get billedMonthly => 'Ditagih bulanan';

  @override
  String get planHighlightPlusCredits => 'Bantuan AI Harian';

  @override
  String get planHighlightPlusAccounts => '2 Akun Rumah Tangga';

  @override
  String get planHighlightAdFree => '100% Bebas Iklan';

  @override
  String get planHighlightRecipeAdapt => 'Adaptasi Resep & OCR Struk';

  @override
  String get planHighlightProCredits => 'AI Maksimal Rumah Tangga';

  @override
  String get planHighlightProAccounts => '6 Akun & 2 Dapur';

  @override
  String get planHighlightPrioritySupport => 'Dukungan Prioritas & Riwayat Lengkap';

  @override
  String get storeBillingNotAvailable => 'Pembayaran toko aplikasi tidak tersedia di perangkat ini.';

  @override
  String get restoringPurchasesWait => 'Memulihkan pembelian... Harap tunggu.';

  @override
  String get restorePurchasesAction => 'Pulihkan Pembelian';

  @override
  String get recordVideo => 'Rekam Video';

  @override
  String get takePhoto => 'Ambil Foto';

  @override
  String get removePhoto => 'Hapus Foto';

  @override
  String get clearAction => 'Bersihkan';

  @override
  String get barcodeSimulationEmulatorHint => 'Anda tetap bisa menyimulasikan pemindaian barcode dengan mengetikkan nomor barcode di bawah (cocok untuk emulator):';

  @override
  String get barcodeNumberFieldLabel => 'Nomor Barcode (cth. 3017620422003)';

  @override
  String get desktopWebBarcodeSimulation => 'Simulasi Desktop / Web';

  @override
  String get cameraSupportedPhysicalDevicesOnly => 'Pemindaian kamera hanya didukung pada perangkat fisik Android & iOS. Masukkan barcode secara manual untuk simulasi:';

  @override
  String earnedBonusCredits(int amount) {
    return 'Mendapatkan +$amount Bonus Sparks!';
  }

  @override
  String get watchAdForBonusCredits => 'Tonton Iklan untuk Bonus Sparks';

  @override
  String get timerFinishedTitle => 'Timer Selesai!';

  @override
  String timerFinishedBody(String recipeTitle) {
    return '$recipeTitle: Langkah masakan telah siap.';
  }

  @override
  String get pantryAlertTitle => 'Peringatan Dapur';

  @override
  String pantryAlertExpiringSoonBody(int count) {
    return 'Ada $count bahan yang segera kedaluwarsa!';
  }

  @override
  String get exportGroceryCartTitle => 'Ekspor Keranjang Belanja';

  @override
  String get storeSayurboxDesc => 'Sayur segar & bahan organik';

  @override
  String get storeAstroDesc => 'Pengantaran kilat 15 menit';

  @override
  String get storeTokopediaDesc => 'Supermarket & toko resmi';

  @override
  String get storeShopeeDesc => 'Promo harian & cashback belanja';

  @override
  String get storeAmazonFreshDesc => 'Pengantaran belanja di hari yang sama (AS)';

  @override
  String get storeInstacartDesc => 'Pengantaran toko lokal';

  @override
  String get storeClipboardDesc => 'Format teks keranjang untuk pesanan';

  @override
  String get sendToChatAction => 'Kirim ke Chat';

  @override
  String get shareListToChat => 'Bagikan Daftar ke Chat';

  @override
  String get householdShoppingListTitle => 'Daftar Belanja Dapur';

  @override
  String get cookWithAiChefTooltip => 'Masak bersama Chef AI';

  @override
  String get autoReplenishStaplesTooltip => 'Pengisian Otomatis Bahan Pokok';

  @override
  String get autoReplenishingStaplesTitle => 'Pengisian Otomatis Bahan Pokok';

  @override
  String get pantryChefCreatorTitle => 'Chef Slera — Pembuat Resep dari Dapur';

  @override
  String get pantryFilterStrict => 'Ketat (Bahan Dapur Saja)';

  @override
  String get pantryFilterFlexible => 'Fleksibel (+Bahan Tambahan)';

  @override
  String get pantryChefCrafting => 'Chef Slera sedang meracik resep...';

  @override
  String get cookAction => 'Masak';

  @override
  String get prevMonthTooltip => 'Bulan sebelumnya';

  @override
  String get nextMonthTooltip => 'Bulan berikutnya';

  @override
  String get sendToSleraChat => 'Kirim ke Slera Chat';

  @override
  String plannedForDate(String date) {
    return 'Direncanakan untuk $date';
  }

  @override
  String get todayAction => 'Hari Ini';

  @override
  String get totalMonthlyOutlay => 'Total Pengeluaran Bulanan';

  @override
  String shoppingPercentageLabel(String pct) {
    return 'Belanja ($pct%)';
  }

  @override
  String cookingPercentageLabel(String pct) {
    return 'Masak ($pct%)';
  }

  @override
  String get collectionNameLabel => 'Nama Daftar';

  @override
  String get collectionDescriptionLabel => 'Deskripsi';

  @override
  String get collectionSaveLabel => 'Simpan Perubahan';

  @override
  String get collectionNotFoundTitle => 'Daftar Tidak Ditemukan';

  @override
  String get collaboratorsTitle => 'Kolaborator';

  @override
  String get deleteCollectionPrompt => 'Hapus Daftar?';

  @override
  String get editDetailsAction => 'Ubah Rincian';

  @override
  String get manageCollaboratorsAction => 'Kelola Kolaborator';

  @override
  String get noItemsInFilter => 'Tidak ada item pada filter ini';

  @override
  String get collectionNameHint => 'cth. Masak Hari Minggu, Camilan Cepat';

  @override
  String get collectionDescriptionHint => 'Untuk apa daftar ini dibuat?';

  @override
  String get collaborativeCollectionTitle => 'Daftar Kolaboratif';

  @override
  String get shareWithHouseholdTitle => 'Bagikan dengan Dapur Keluarga';

  @override
  String errorCreatingCollection(String error) {
    return 'Gagal membuat daftar: $error';
  }

  @override
  String get createdCollectionAndSaved => 'Daftar berhasil dibuat dan item disimpan!';

  @override
  String get newCollectionAction => 'Daftar Baru';

  @override
  String get tasteRescueTooltip => 'Pertolongan Rasa';

  @override
  String get openCookingModeTooltip => 'Buka Mode Masak';

  @override
  String get prevStepAction => 'Sebelumnya';

  @override
  String get fullViewAction => 'Layar Penuh';

  @override
  String get voiceStepNav => 'Navigasi Langkah';

  @override
  String get voiceIngredientsView => 'Tampilan Bahan';

  @override
  String get voiceKitchenTimers => 'Timer Dapur';

  @override
  String get tasteRescueSheetTitle => 'Pertolongan Rasa & Solusi Dapur';

  @override
  String get saveToCollectionEllipsis => 'Simpan ke Daftar...';

  @override
  String get scheduleMealPrepEllipsis => 'Jadwalkan Masak...';

  @override
  String get claimAsCreator => 'Klaim sebagai Pembuat';

  @override
  String get claimRecipeAuthorship => 'Klaim Hak Cipta Resep';

  @override
  String get verifiedSocialHandle => 'Username Media Sosial Terverifikasi';

  @override
  String get verifyAndClaimRecipe => 'Verifikasi & Klaim Resep';

  @override
  String swapIngredientTitle(String ingredient) {
    return 'Ganti $ingredient';
  }

  @override
  String get noReviewsYet => 'Belum ada ulasan';

  @override
  String get costPerServing => 'HPP / Porsi';

  @override
  String totalCostEstimate(String amount) {
    return 'Total HPP: $amount';
  }

  @override
  String grossMarginPercent(String margin) {
    return 'Margin: $margin%';
  }

  @override
  String yieldServingsCount(int servings) {
    return 'Hasil $servings Porsi';
  }

  @override
  String get addVideoToBite => 'Tambah Video ke Bite';

  @override
  String get createBiteTitle => 'Buat Bite';

  @override
  String get biteTitleHint => 'cth. Nasi Goreng Bawang Putih Renyah 5 Menit';

  @override
  String get publishingBite => 'Menerbitkan Bite...';

  @override
  String get publishBite => 'Terbitkan Bite';

  @override
  String get changeVideo => 'Ganti Video';

  @override
  String get removeAction => 'Hapus';

  @override
  String get changeAction => 'Ganti';

  @override
  String get shareBiteTooltip => 'Bagikan Bite';

  @override
  String get biteSubmittedForReview => 'Bite berhasil dikirim untuk ditinjau! Akan tampil setelah disetujui.';

  @override
  String get enterCaptionHint => 'Tulis caption...';

  @override
  String get categoryLabel => 'Kategori';

  @override
  String get linkToRecipeOptional => 'Tautkan ke Resep (Opsional)';

  @override
  String get noneOption => 'Tidak ada';

  @override
  String get uploadingEllipsis => 'Mengunggah...';

  @override
  String get selectRecipeTitle => 'Pilih Resep';

  @override
  String errorLoadingRecipes(String error) {
    return 'Gagal memuat resep: $error';
  }

  @override
  String get filtersTooltip => 'Filter';

  @override
  String get noSleraBitesFound => 'Slera Bites Tidak Ditemukan';

  @override
  String get couldNotLoadBites => 'Tidak dapat memuat Slera Bites';

  @override
  String get loadingProfile => 'Memuat profil...';

  @override
  String get errorLoadingUser => 'Gagal memuat pengguna';

  @override
  String get errorTitle => 'Terjadi Kesalahan';

  @override
  String get instagramLabel => 'Instagram';

  @override
  String get tiktokLabel => 'TikTok';

  @override
  String get youtubeLabel => 'YouTube';

  @override
  String get profilePhotoTooltip => 'Foto Profil';

  @override
  String get shareInviteLink => 'Bagikan Tautan Undangan';

  @override
  String get copyInviteCode => 'Salin Kode Undangan';

  @override
  String get privacyPolicyTitle => 'Kebijakan Privasi Slera';

  @override
  String get privacyAudienceEveryone => 'Semua Orang';

  @override
  String get privacyAudienceFollowers => 'Orang yang Anda ikuti';

  @override
  String failedToClearCache(String label, String error) {
    return 'Gagal membersihkan $label: $error';
  }

  @override
  String get clearAllCachesConfirm => 'Bersihkan Semua Cache?';

  @override
  String get storageAndDataTitle => 'Penyimpanan & Data';

  @override
  String get refreshAction => 'Segarkan';

  @override
  String failedToCalcStorage(String error) {
    return 'Gagal menghitung penggunaan penyimpanan: $error';
  }

  @override
  String get retryAction => 'Coba Lagi';

  @override
  String get cachedImagesAndRecipes => 'Cache Gambar & Resep';

  @override
  String get cachedImagesDesc => 'Foto resep, avatar, gambar bahan';

  @override
  String get audioAndVideoClips => 'Klip Audio & Video';

  @override
  String get audioAndVideoDesc => 'Pesan suara, audio langkah resep, video bites';

  @override
  String get chatMediaAndPreviews => 'Media Chat & Pratinjau';

  @override
  String get chatMediaDesc => 'Foto chat yang diedit, rekaman pesan suara';

  @override
  String get tempFilesAndCache => 'File Sementara & Cache';

  @override
  String get tempFilesDesc => 'File kerja sementara, rekaman cache offline';

  @override
  String get youHaveBlockedUser => 'Anda telah memblokir pengguna ini.';

  @override
  String get messagesRestricted => 'Pesan Dibatasi';

  @override
  String get shareProfile => 'Bagikan Profil';

  @override
  String get profileLinkCopied => 'Tautan profil disalin ke papan klip';

  @override
  String get notificationsUnmuted => 'Notifikasi dinyalakan';

  @override
  String get notificationsMuted => 'Notifikasi dibisukan';

  @override
  String get failedToDeleteChat => 'Gagal menghapus chat';

  @override
  String failedToStartCall(String error) {
    return 'Gagal memulai panggilan: $error';
  }

  @override
  String failedToStartGroupCall(String error) {
    return 'Gagal memulai panggilan grup: $error';
  }

  @override
  String get callMicrophonePermissionRequired => 'Izin Mikrofon Diperlukan';

  @override
  String get callMicrophonePermissionExplanation => 'Slera memerlukan akses mikrofon untuk melakukan panggilan audio dan video. Silakan aktifkan izin mikrofon di pengaturan perangkat.';

  @override
  String get callCameraPermissionRequired => 'Izin Kamera Diperlukan';

  @override
  String get callCameraPermissionExplanation => 'Slera memerlukan akses kamera untuk panggilan video. Silakan aktifkan izin kamera di pengaturan perangkat.';

  @override
  String get noSharedDocuments => 'Belum ada dokumen yang dibagikan';

  @override
  String get noInteractiveItems => 'Belum ada item interaktif';

  @override
  String get goToMessage => 'Buka pesan';

  @override
  String clearedHistoryForCount(int count) {
    return 'Riwayat $count chat dibersihkan';
  }

  @override
  String get pinUnpinAction => 'Sematkan / Lepas Sematan';

  @override
  String get muteAction => 'Bisukan';

  @override
  String get markReadUnread => 'Tandai dibaca / belum dibaca';

  @override
  String get pinnedLabel => 'Disematkan';

  @override
  String get mutedLabel => 'Dibisukan';

  @override
  String get markAsUnreadAction => 'Tandai belum dibaca';

  @override
  String get selectAction => 'Pilih';

  @override
  String get leaveGroupAction => 'Keluar grup';

  @override
  String get deleteGroupAction => 'Hapus grup';

  @override
  String get leftGroupSuccess => 'Telah keluar dari grup';

  @override
  String get groupDeletedSuccess => 'Grup telah dihapus';

  @override
  String get imageAttachedFromClipboard => 'Gambar dilampirkan dari papan klip';

  @override
  String failedToEditMessage(String error) {
    return 'Gagal mengedit pesan: $error';
  }

  @override
  String failedToUploadMedia(String error) {
    return 'Gagal mengunggah media: $error';
  }

  @override
  String failedToForwardMessage(String error) {
    return 'Gagal meneruskan pesan: $error';
  }

  @override
  String get activeGroupCall => 'Panggilan Grup Sedang Berlangsung';

  @override
  String get callInProgressTapToJoin => 'Panggilan berlangsung · Ketuk untuk bergabung';

  @override
  String get joinCallAction => 'Gabung';

  @override
  String get restrictedMessagesFollowersOnly => 'Anda tidak dapat mengirim pesan kepada pengguna ini karena mereka hanya menerima pesan dari akun yang mereka ikuti.';

  @override
  String get failedToSendVoiceNote => 'Gagal mengirim pesan suara';

  @override
  String failedToLoadImageForEditing(String error) {
    return 'Gagal memuat gambar untuk diedit: $error';
  }

  @override
  String get savingToGalleryWait => 'Menyimpan ke galeri...';

  @override
  String get storagePermissionDenied => 'Izin akses penyimpanan ditolak';

  @override
  String get savedToPhotos => 'Tersimpan di Galeri Foto';

  @override
  String failedToSaveMedia(String error) {
    return 'Gagal menyimpan: $error';
  }

  @override
  String get imageCopied => 'Gambar disalin';

  @override
  String get imageLinkCopied => 'Tautan gambar disalin';

  @override
  String get messageCopied => 'Pesan disalin';

  @override
  String get editingMessage => 'Mengedit Pesan';

  @override
  String get chatOptions => 'Opsi chat';

  @override
  String get forwardAction => 'Teruskan';

  @override
  String get shareAction => 'Bagikan';

  @override
  String failedToUpdateGroupImage(String error) {
    return 'Gagal memperbarui foto grup: $error';
  }

  @override
  String failedToRemoveGroupImage(String error) {
    return 'Gagal menghapus foto grup: $error';
  }

  @override
  String get editGroupName => 'Ubah Nama Grup';

  @override
  String get groupNameLabel => 'Nama Grup';

  @override
  String get editGroupDescription => 'Ubah Deskripsi Grup';

  @override
  String get addGroupDescriptionHint => 'Tambah topik atau deskripsi grup...';

  @override
  String get removeMemberAction => 'Keluarkan Anggota';

  @override
  String get groupInfoTitle => 'Info Grup';

  @override
  String get filterParticipantsHint => 'Cari anggota...';

  @override
  String get addGroupMembersTitle => 'Tambah Anggota';

  @override
  String addedMembersCount(int count) {
    return 'Berhasil menambahkan $count anggota ke grup';
  }

  @override
  String failedToAddMembers(String error) {
    return 'Gagal menambahkan anggota: $error';
  }

  @override
  String get searchFriendsToAdd => 'Cari teman untuk ditambahkan...';

  @override
  String get createGroupTitle => 'Buat Grup';

  @override
  String get groupPhotoLabel => 'Foto Grup';

  @override
  String get groupDescriptionOptional => 'Topik atau deskripsi grup (opsional)';

  @override
  String get searchFriendsHint => 'Cari teman berdasarkan nama atau @username...';

  @override
  String get viewProfileAction => 'Lihat Profil';

  @override
  String messageUserAction(String username) {
    return 'Kirim pesan ke $username';
  }

  @override
  String get removeFromGroupAction => 'Keluarkan dari Grup';

  @override
  String get addMembersButton => 'Tambah';

  @override
  String get addAnnotationText => 'Tambah Teks';

  @override
  String get enterAnnotationHint => 'Masukkan teks anotasi...';

  @override
  String get applyAction => 'Terapkan';

  @override
  String get chooseAppToOpen => 'Pilih Aplikasi untuk Membuka...';

  @override
  String get choosePhotosVideos => 'Pilih Foto / Video';

  @override
  String get openAppSettings => 'Buka Pengaturan Aplikasi';

  @override
  String get disappearingMediaTitle => 'Media Sekali Lihat';

  @override
  String get disappearingOff => 'Mati (Simpan Permanen)';

  @override
  String get disappearingOffDesc => 'Penerima dapat melihat dan memutar ulang kapan saja';

  @override
  String get disappearsImmediately => 'Hilang segera setelah dibuka';

  @override
  String disappearsAfterSeconds(int seconds) {
    return 'Hilang $seconds detik setelah dibuka';
  }

  @override
  String get forwardToTitle => 'Teruskan ke...';

  @override
  String get searchChatsPeople => 'Cari chat atau orang...';

  @override
  String get viewActivityAction => 'Lihat Aktivitas';

  @override
  String get openInMapsAction => 'Buka di Peta';

  @override
  String get reactTooltip => 'Reaksi';

  @override
  String get moreOptionsTooltip => 'Opsi lainnya';

  @override
  String get failedToLoadVideo => 'Gagal memuat video';

  @override
  String addedItemToPantryToast(String name) {
    return 'Berhasil menambahkan $name ke dapur!';
  }

  @override
  String addedItemToShoppingToast(String name) {
    return 'Berhasil menambahkan $name ke daftar belanja!';
  }

  @override
  String get closePollAction => 'Tutup Polling';

  @override
  String sentToRoomToast(String roomName) {
    return 'Terkirim ke $roomName!';
  }

  @override
  String get startingRecording => 'Memulai rekaman...';

  @override
  String get continueRecordingTooltip => 'Lanjutkan rekaman';

  @override
  String get pauseAndPreviewTooltip => 'Jeda & Pratinjau';

  @override
  String get pleaseEnterPollQuestion => 'Silakan masukkan pertanyaan polling';

  @override
  String get pleaseProvideAtLeastTwoOptions => 'Harap berikan setidaknya 2 pilihan jawaban';

  @override
  String failedToCreatePoll(String error) {
    return 'Gagal membuat polling: $error';
  }

  @override
  String get tabLists => 'Daftar';

  @override
  String get searchCollectionsPrompt => 'Jelajahi daftar resep dan koleksi masakan';

  @override
  String get sortQuickest => 'Tercepat';

  @override
  String get sortRating => 'Rating Tertinggi';

  @override
  String get sortPantryMatch => 'Cocok Dapur';

  @override
  String get sortExpiringSoon => 'Kadaluarsa Terdekat';

  @override
  String get sortNameAz => 'Nama (A-Z)';

  @override
  String get sortQuantity => 'Jumlah';

  @override
  String get sortCost => 'Hemat';

  @override
  String get sortDefault => 'Bawaan';

  @override
  String get sortBy => 'Urutkan';

  @override
  String get sortToBuyFirst => 'Perlu Dibeli Dulu';

  @override
  String get filterDietary => 'Pola Makan';

  @override
  String get filterMealType => 'Jenis Makanan';

  @override
  String get filterHalal => 'Halal';

  @override
  String get filterVegetarian => 'Vegetarian';

  @override
  String get filterVegan => 'Vegan';

  @override
  String get filterGlutenFree => 'Bebas Gluten';

  @override
  String get filterExpiringSoon => 'Segera Kadaluarsa';

  @override
  String get filterLowStock => 'Stok Menipis';

  @override
  String get filterUnchecked => 'Perlu Dibeli';

  @override
  String get filterChecked => 'Selesai';

  @override
  String get kitchenActionHubTitle => 'Aksi Dapur';

  @override
  String get kitchenActionHubSubtitle => 'Pindai, rekam, atau tambah bahan';

  @override
  String get kitchenToolsTitle => 'Menu & Alat Dapur';

  @override
  String get kitchenToolsSubtitle => 'Chef AI, radar pasar pangan, dan integrasi pintar';

  @override
  String get kitchenInsightsTitle => 'Wawasan Dapur';

  @override
  String get kitchenInsightsExpand => 'Lihat wawasan';

  @override
  String get kitchenInsightsCollapse => 'Sembunyikan wawasan';

  @override
  String kitchenInsightsCount(int count) {
    return '$count wawasan tersedia';
  }

  @override
  String get recipeTabCook => 'Masak';

  @override
  String get recipeTabCost => 'Biaya';

  @override
  String get recipeTabVariations => 'Variasi';

  @override
  String get recipeTabReviews => 'Ulasan';

  @override
  String recipeAddMissingToShopping(int count) {
    return 'Tambah Bahan Kurang ($count)';
  }

  @override
  String get startCookingCta => 'Mulai Masak';

  @override
  String get add => 'Tambah';

  @override
  String homeGreetingMorning(String name) {
    return 'Selamat pagi, $name';
  }

  @override
  String homeGreetingAfternoon(String name) {
    return 'Selamat siang, $name';
  }

  @override
  String homeGreetingEvening(String name) {
    return 'Selamat malam, $name';
  }

  @override
  String get homeGreetingChef => 'Chef';

  @override
  String get homeTodayPlanTitle => 'Rencana Masak Hari Ini';

  @override
  String get homeReadyToCookHeroTitle => 'Siap Masak Malam Ini';

  @override
  String get homeReadyToCookHeroSubtitle => 'Semua bahan tersedia lengkap di dapurmu!';

  @override
  String get homeEmptyHeroTitle => 'Mau masak apa hari ini?';

  @override
  String get homeEmptyHeroSubtitle => 'Jelajahi resep sesuai bahan dapurmu atau buat kreasi baru dengan AI.';

  @override
  String get homeStartCooking => 'Mulai Masak';

  @override
  String get homeExploreRecipes => 'Jelajahi Resep';

  @override
  String get homeQuickActionReadyToCook => 'Siap Masak';

  @override
  String get homeQuickActionAiRecipe => 'Resep AI';

  @override
  String get homeQuickActionMealPlan => 'Rencana Menu';

  @override
  String get homeQuickActionFoodReels => 'Slera Bites';

  @override
  String get homeFilterAll => 'Semua Resep';

  @override
  String homeFilterReadyToCook(int count) {
    return 'Siap Masak ($count)';
  }

  @override
  String homeFilterPantryMatch(int count) {
    return 'Sesuai Dapur ($count)';
  }

  @override
  String homeKitchenPulseInStock(int count) {
    return '$count di dapur';
  }

  @override
  String homeKitchenPulseToBuy(int count) {
    return '$count belanja';
  }

  @override
  String homeKitchenPulseExpiring(int count) {
    return '$count segera kedaluwarsa';
  }

  @override
  String get homeUpgradeNow => 'Upgrade Sekarang';

  @override
  String get homeNoReelsFound => 'Belum ada video bites';

  @override
  String homeDaysLeft(int days) {
    return 'sisa ${days}h';
  }

  @override
  String get homeExpiredBadge => 'Kedaluwarsa';

  @override
  String get foodIntelligenceActionLabel => 'Intel Pangan';

  @override
  String foodIntelligenceCommercialServings(int count) {
    return '$count porsi';
  }

  @override
  String get cateringSellingPriceLabel => 'Harga Jual / Porsi';

  @override
  String get cateringTotalQuotationLabel => 'Total Nilai Penawaran';

  @override
  String get cateringInternalFinancialSummary => 'Ringkasan Keuangan Internal';

  @override
  String get cateringFoodCostPctLabel => 'Biaya Bahan (HPP) %';

  @override
  String get cateringTotalCogsLabel => 'Total HPP Bahan';

  @override
  String get cateringGrossProfitLabel => 'Estimasi Laba Kotor';

  @override
  String cateringShareQuotationSubject(String title) {
    return 'Penawaran Katering - $title';
  }

  @override
  String get tierActiveBadge => 'Tier Aktif';

  @override
  String get foodIntelligenceOpenHub => 'Buka Hub Inteligensi Pangan';

  @override
  String get marketRadarMyBasketTab => 'Keranjang Saya';

  @override
  String get marketRadarCommodityTab => 'Indeks Pasar';

  @override
  String get marketRadarCheapestOneStop => 'Toko Termurah Satu Tempat';

  @override
  String marketRadarSaveAmount(String amount) {
    return 'Hemat $amount';
  }

  @override
  String get marketRadarSmartBrandTitle => 'Optimasi Brand Pintar';

  @override
  String get marketRadarSmartBrandSubtitle => 'Beralih ke merek alternatif berkualitas & merek toko';

  @override
  String marketRadarSmartBrandSavings(String amount) {
    return 'Hemat hingga $amount dengan pilihan brand pintar';
  }

  @override
  String get marketRadarSplitTripTitle => 'Strategi Rute Belanja Kombinasi';

  @override
  String get marketRadarSplitTripSubtitle => 'Beli bahan kemasan di minimarket & bahan segar di pasar tradisional';

  @override
  String marketRadarSplitTripSavings(String amount) {
    return 'Hemat ekstra $amount dengan membagi rute belanja';
  }

  @override
  String get marketRadarOriginalChoices => 'Pilihan Asli';

  @override
  String get marketRadarSmartChoices => 'Brand Pintar';

  @override
  String get marketRadarPlusBadge => 'Slera Plus';

  @override
  String get marketRadarApplyAlternative => 'Ganti';

  @override
  String get marketRadarApplied => 'Diganti';

  @override
  String get marketRadarEmptyBasketPrompt => 'Tambahkan barang ke daftar belanja untuk melihat perbandingan harga toko & brand.';

  @override
  String get marketRadarUpgradeForFullRoute => 'Upgrade ke Slera Plus untuk membuka rute belanja lengkap & hemat maksimal.';

  @override
  String get marketRadarSembakoTab => '9 Bahan Pokok';

  @override
  String get marketRadarTopMovers => 'Pergerakan Terbesar Hari Ini';

  @override
  String get marketRadarSearchHint => 'Cari harga beras, telur, cabai...';

  @override
  String get marketRadarCatAll => 'Semua';

  @override
  String get marketRadarCatStrategic => 'Komoditas Strategis';

  @override
  String get marketRadarCatProtein => 'Protein & Daging';

  @override
  String get marketRadarCatProduce => 'Sayur & Bumbu';

  @override
  String get marketRadarCatPantry => 'Pantry & Minyak';

  @override
  String get marketRadarEmptyCommodityTitle => 'Belum Ada Indeks Harga';

  @override
  String get marketRadarEmptyCommodityMsg => 'Data harga pasar belum tercatat untuk kategori atau wilayah ini. Catatan belanja komunitas akan memperbarui indeks ini.';

  @override
  String get marketRadarEmptySembakoTitle => 'Data Sembako Belum Tersedia';

  @override
  String get marketRadarEmptySembakoMsg => 'Belum ada data agregat 9 bahan pokok untuk wilayah ini. Data akan otomatis terupdate saat transaksi pasar tersedia.';

  @override
  String get marketRadarBannerTitle => 'Tren Harga Pasar & Komoditas';

  @override
  String get marketRadarBannerSubtitle => 'Pantau pergerakan harga sembako & toko termurah di wilayah Anda';

  @override
  String get marketRadarLiveBadge => 'LIVE';

  @override
  String get marketRadarOfflineBadge => 'Tersimpan (Offline)';

  @override
  String get marketRadarStrategicBadge => 'Strategis';

  @override
  String marketRadarRangeLabel(String min, String max, String unit) {
    return 'Rentang: $min - $max / $unit';
  }

  @override
  String marketRadarRangeNoUnitLabel(String min, String max) {
    return 'Rentang: $min - $max';
  }

  @override
  String get marketRadarStableBadge => 'Stabil';

  @override
  String get marketRadarTradMarket => 'Pasar Tradisional';

  @override
  String get marketRadarSupermarket => 'Supermarket';

  @override
  String get marketRadarCheapestBadge => 'Termurah';

  @override
  String get marketRadarNational => 'Nasional';

  @override
  String marketRadarLoadFailed(String error) {
    return 'Gagal memuat indeks komoditas: $error';
  }

  @override
  String get marketRadarSembakoSectionTitle => '9 Bahan Pokok (Sembako)';

  @override
  String get settingsStorageManagementSubtitle => 'Kelola cache & penyimpanan offline';

  @override
  String get settingsVoiceCommandsTitle => 'Panduan Perintah Suara';

  @override
  String get settingsVoiceCommandsSubtitle => 'Lihat daftar perintah suara untuk memasak';

  @override
  String get settingsWhoCanMessageTitle => 'Siapa yang dapat mengirim pesan';

  @override
  String get settingsWhoCanMessageSubtitle => 'Pilih siapa yang diizinkan mengirim pesan chat langsung';

  @override
  String get storageAppCacheAndData => 'Cache & Data Aplikasi';

  @override
  String get storageLegendImages => 'Gambar';

  @override
  String get storageLegendAudioVideo => 'Audio / Video';

  @override
  String get storageLegendChatMedia => 'Media Chat';

  @override
  String get storageLegendTempFiles => 'File Sementara';

  @override
  String get storageCategoriesTitle => 'Kategori Penyimpanan';

  @override
  String get storageClearAllButton => 'Hapus Semua Media Cache';

  @override
  String get storageOfflineActiveTitle => 'Akses Offline Aktif';

  @override
  String get storageOfflineActiveDesc => 'Resep, Dapur, Belanja, dan Mode Masak bekerja secara offline menggunakan cache disk lokal.';

  @override
  String storageClearedSuccess(String label) {
    return '$label berhasil dibersihkan';
  }

  @override
  String get storageClearAllConfirmDesc => 'Ini akan menghapus semua media terunduh, cache gambar resep, catatan suara, dan file pratinjau sementara dari perangkat Anda. Data yang tersimpan di server tidak akan dihapus.';

  @override
  String get storageClearAllConfirmAction => 'Hapus Semua';

  @override
  String get storageAllCachesLabel => 'Semua cache';

  @override
  String get storageImageCacheLabel => 'Cache gambar';

  @override
  String get storageAudioVideoCacheLabel => 'Cache audio & video';

  @override
  String get storageChatMediaCacheLabel => 'Cache media chat';

  @override
  String get storageTempFilesLabel => 'File sementara';

  @override
  String zeroWasteAlert(int count) {
    return 'Peringatan Bebas Sampah: $count Bahan Kedaluwarsa';
  }

  @override
  String zeroWastePointsBonus(int points) {
    return 'Cegah sisa makanan & dapatkan +$points Poin Slera!';
  }

  @override
  String pantryConsumedToast(String name) {
    return '$name telah digunakan';
  }

  @override
  String get pantryChefIdeasPantryOnly => 'Tanya Chef Slera ide masakan dari stok...';

  @override
  String get pantryChefIdeasExtras => 'Tanya Chef Slera (+bahan tambahan)...';

  @override
  String recipeServingsAndIngredients(num servings, int count) {
    return '$servings Porsi • $count Bahan';
  }

  @override
  String recipeMoreItemsCount(int count) {
    return '+$count bahan lainnya';
  }

  @override
  String get pantryChefWelcomeGreeting => 'Halo! Saya Chef Slera. Beritahu saya hidangan apa yang ingin kamu masak, atau minta ide resep dari bahan stok dapurmu!';

  @override
  String get pantryChefErrorMessage => 'Saya mengalami kendala memeriksa bahan resep. Bisakah kamu bertanya lagi?';

  @override
  String get pantryChefBannerTitle => 'Chef Slera — Masak dari Stok Dapur';

  @override
  String get pantryChefBannerSubtitle => 'Buat resep khusus dengan AI menggunakan bahan yang kamu miliki.';

  @override
  String get minThresholdLabel => 'Batas Minimum (≤)';

  @override
  String get restockAmountLabel => 'Jumlah Restock (+)';

  @override
  String get triggerWhenLow => 'Saat Menipis';

  @override
  String get triggerWeekly => 'Jadwal Mingguan';

  @override
  String get triggerBoth => 'Keduanya';

  @override
  String substitutionsForIngredient(String ingredient) {
    return 'Substitusi untuk \"$ingredient\"';
  }

  @override
  String get noSubstitutionsFound => 'Tidak ditemukan substitusi langsung.';

  @override
  String get inYourPantry => 'Di Dapur Anda';

  @override
  String estimatedSavings(num percent) {
    return 'Hemat ~$percent%';
  }

  @override
  String communityVerified(int count) {
    return '$count terverifikasi';
  }

  @override
  String substitutionRatio(String ratio) {
    return 'Rasio: $ratio';
  }

  @override
  String useSubstitution(String name) {
    return 'Gunakan $name';
  }

  @override
  String get failedToLoadSubstitutions => 'Gagal memuat substitusi';

  @override
  String get enterCreatorHandlePrompt => 'Silakan masukkan nama akun kreator Anda';

  @override
  String get recipeClaimedSuccess => '👑 Resep berhasil diklaim! Kepemilikan diperbarui.';

  @override
  String get claimVerificationFailed => 'Verifikasi klaim gagal.';

  @override
  String get claimSubmissionFailed => 'Gagal mengirim permintaan klaim.';

  @override
  String get unknownCreator => 'Kreator Tidak Dikenal';

  @override
  String originalImportedCreator(String creator) {
    return 'Kreator sumber impor: \"$creator\"';
  }

  @override
  String get quotationSummaryTitle => '📋 *RINGKASAN PENAWARAN KATERING*';

  @override
  String quotationMenuLabel(String title) {
    return 'Menu: $title';
  }

  @override
  String quotationVolumeLabel(int servings) {
    return 'Volume: $servings porsi';
  }

  @override
  String quotationSellingPriceLabel(String price) {
    return 'Harga Jual: $price / porsi';
  }

  @override
  String quotationTotalValueLabel(String total) {
    return 'Total Nilai Penawaran: $total';
  }

  @override
  String get quotationFinancialAnalysisTitle => '📊 *ANALISIS HPP & MARGIN (INTERNAL)*';

  @override
  String quotationEstimatedCogsLabel(String cogs, String pct) {
    return 'Estimasi HPP: $cogs / porsi ($pct%)';
  }

  @override
  String quotationTotalCogsLabel(String cogs) {
    return 'Total HPP Bahan: $cogs';
  }

  @override
  String quotationProjectedProfitLabel(String profit, String pct) {
    return 'Proyeksi Gross Profit: $profit ($pct% Margin)';
  }

  @override
  String get quotationTopDriversTitle => '🥩 *KOMPONEN BIAYA TERBESAR (PARETO)*:';

  @override
  String get quotationCreatedWithSlera => 'Dibuat via Slera Food Intelligence ⚡';

  @override
  String get errorAppIntegrityFailed => 'Verifikasi integritas aplikasi gagal. Ini biasanya terjadi jika App Check atau Play Integrity belum dikonfigurasi.';

  @override
  String get errorTooManyAttemptsRateLimit => 'Terlalu banyak percobaan. Anda mencapai batas sementara. Tunggu beberapa menit sebelum mengimpor resep lagi.';

  @override
  String get errorAiQuotaPermissionDenied => 'Akses ditolak. Pastikan Anda telah masuk dan memiliki kuota fitur AI yang cukup.';

  @override
  String shoppingBoughtBy(String shopperName) {
    return 'Dibeli oleh $shopperName';
  }

  @override
  String shoppingAddedBy(String addedByName) {
    return 'Ditambahkan oleh $addedByName';
  }

  @override
  String get shoppingExportCart => 'Ekspor Keranjang';

  @override
  String get shoppingStorePriceSpread => 'Perbandingan Harga Toko';

  @override
  String shoppingSaveUpTo(String percent) {
    return 'Hemat hingga $percent%';
  }

  @override
  String shoppingExportCartSubtitle(int count) {
    return 'Pilih toko pesan antar belanjaan pilihanmu ($count item)';
  }

  @override
  String get storeClipboardWhatsApp => 'Salin Teks / WhatsApp';

  @override
  String shoppingCartCopiedOpening(String store) {
    return 'Daftar belanja disalin ke papan klip & membuka $store!';
  }

  @override
  String get shoppingCartCopied => 'Daftar belanja disalin ke papan klip!';

  @override
  String stepNumberBadge(int number) {
    return 'LANGKAH $number';
  }

  @override
  String groupCookActive(int count) {
    return 'Masak Bersama ($count aktif)';
  }

  @override
  String get assignStep => 'Pilih Langkah';

  @override
  String get startGroupCook => 'Mulai Masak Bersama';

  @override
  String get groupCookStarted => 'Sesi masak bersama dimulai!';

  @override
  String get groupCookEnded => 'Sesi masak bersama berakhir';

  @override
  String get endGroupCook => 'Akhiri Masak Bersama';

  @override
  String get leaveGroupCook => 'Tinggalkan Masak Bersama';

  @override
  String get mealPrepBatchTitle => 'Jadwal & Urutan Batch Meal Prep';

  @override
  String mealPrepBatchSummary(int count, int minutes) {
    return '$count Menu Siap Masak • ~$minutes mnt';
  }

  @override
  String mealPrepCompletedTasks(int done, int total) {
    return '$done / $total selesai';
  }

  @override
  String get mealPrepTimeline => 'Timeline Urutan';

  @override
  String get mealPrepCombinedGrocery => 'Bahan Gabungan';

  @override
  String get mealPrepStorageReheat => 'Panduan Simpan';

  @override
  String get instantFixes => 'Solusi Instan';

  @override
  String get askAiChef => 'Tanya AI Chef';

  @override
  String get dishStyle => 'Kategori Hidangan:';

  @override
  String get dishStyleAll => 'Semua';

  @override
  String get dishStyleSoups => 'Kuah / Sup / Gulai';

  @override
  String get dishStyleStirFry => 'Tumis / Goreng / Kering';

  @override
  String get tasteTroubleshootingPrompt => 'Belum menemukan solusi yang pas?';

  @override
  String get tasteTroubleshootingDesc => 'Prioritaskan template di atas. Jika kondisi masakan Anda kompleks, Anda dapat berkonsultasi dengan AI Chef.';

  @override
  String get consultAiChef => 'Konsultasikan dengan AI Chef';

  @override
  String inYourPantryItem(String item) {
    return 'Tersedia di Dapur: $item';
  }

  @override
  String get aiChefDiagnosis => 'Diagnosis AI Chef';

  @override
  String get actionSteps => 'Langkah Tindakan:';

  @override
  String utilizingPantryStock(String item) {
    return 'Memanfaatkan stok dapur: $item';
  }

  @override
  String get cookingFinishFailed => 'Gagal menyelesaikan proses masak dan memperbarui stok dapur. Silakan coba lagi.';

  @override
  String get feedAll => 'Semua';

  @override
  String get feedCookable => 'Siap Masak';

  @override
  String get noCookableVideos => 'Tidak Ada Video yang Siap Dimasak';

  @override
  String get noVideosAvailable => 'Belum ada video tersedia';

  @override
  String get noCookableVideosDesc => 'Bahan di dapur Anda belum mencukupi 100% untuk video saat ini.';

  @override
  String get checkBackLaterBites => 'Cek kembali nanti untuk video baru!';

  @override
  String get goToPantry => 'Buka Dapur';

  @override
  String get savedAction => 'Tersimpan';

  @override
  String get saveAction => 'Simpan';

  @override
  String get reportBite => 'Laporkan Bite';

  @override
  String get shareViaOtherApps => 'Bagikan via aplikasi lain...';

  @override
  String get uploadBiteVideo => 'Unggah Video Bite';

  @override
  String get failedToLoadRecipes => 'Gagal memuat resep';

  @override
  String get notSignedIn => 'Belum masuk akun';

  @override
  String get attachRecipeRequired => 'Harap tautkan resep terstruktur ke Bite ini.';

  @override
  String get selectVideoFileRequired => 'Harap pilih berkas video.';

  @override
  String get enterBiteTitleRequired => 'Harap masukkan judul untuk Bite Anda.';

  @override
  String get bitePublishedSuccess => 'Bite berhasil diunggah dan siap dimasak!';

  @override
  String get categoryCookingHacks => 'Tips Memasak';

  @override
  String get categoryQuickMeals => 'Menu Kilat';

  @override
  String get categoryUrbanGarden => 'Kebun Kota';

  @override
  String get categoryHardwareReview => 'Ulasan Alat Masak';

  @override
  String get categoryBakingPastry => 'Kue & Pastry';

  @override
  String get categoryStreetFood => 'Jajanan Kaki Lima';

  @override
  String messagesRestrictedFromUser(String name) {
    return '$name hanya menerima pesan dari akun yang mereka ikuti.';
  }

  @override
  String get likeBiteFailed => 'Gagal memperbarui status suka. Silakan coba lagi.';

  @override
  String get saveBiteFailed => 'Gagal menyimpan bite. Silakan coba lagi.';

  @override
  String get biteCommentsAttachedRecipe => 'Komentar pada resep tertaut';

  @override
  String get monthlyBilling => 'Bulanan';

  @override
  String get annualBilling => 'Tahunan';

  @override
  String savePercent(String percent) {
    return 'Hemat $percent%';
  }

  @override
  String get mostPopularBadge => 'PALING POPULER';

  @override
  String get recentSearches => 'Pencarian Terkini';

  @override
  String get clearHistory => 'Hapus Riwayat';

  @override
  String get searchSuggestions => 'Saran Pencarian';

  @override
  String get popularSearches => 'Pencarian Populer';

  @override
  String get noSearchHistory => 'Belum ada riwayat pencarian';

  @override
  String get leaveGroupConfirmTitle => 'Keluar dari Grup';

  @override
  String get leaveGroupConfirmMessage => 'Apakah kamu yakin ingin keluar dari grup ini? Kamu tidak akan lagi menerima pesan baru.';

  @override
  String get deleteGroupConfirmTitle => 'Hapus Grup';

  @override
  String get deleteGroupConfirmMessage => 'Apakah kamu yakin ingin menghapus grup ini? Semua pesan dan media akan dihapus untuk semua orang.';

  @override
  String get sharingRestrictedToast => 'Penerusan pesan dibatasi di chat ini';

  @override
  String get sharingEnabledToast => 'Penerusan pesan diaktifkan untuk chat ini';

  @override
  String get householdCodeCopied => 'Kode dapur disalin ke papan klip';

  @override
  String get addFromHousehold => 'Tambah dari Dapur';

  @override
  String get noBlockedUsers => 'Tidak ada pengguna yang diblokir';

  @override
  String get failedToLoadBlockedUsers => 'Gagal memuat pengguna yang diblokir';

  @override
  String userUnblockSuccess(String name) {
    return '$name telah dibuka blokirnya.';
  }

  @override
  String failedToUnblockUser(String error) {
    return 'Gagal membuka blokir pengguna: $error';
  }

  @override
  String get unblock => 'Buka Blokir';

  @override
  String get noReportsSubmitted => 'Belum ada laporan yang dikirim';

  @override
  String get failedToLoadReports => 'Gagal memuat laporan';

  @override
  String reportReasonPrefix(String reason) {
    return 'Alasan: $reason';
  }

  @override
  String get soundAndHaptics => 'Suara & Haptik';

  @override
  String get soundHapticsSubtitle => 'Umpan balik suara dan getaran halus untuk belanja, dapur, memasak, dan panggilan.';

  @override
  String get soundEffectsTitle => 'Efek Suara';

  @override
  String get soundEffectsSubtitle => 'Putar nada audio untuk ketukan, item, alarm, dan pesan';

  @override
  String get hapticFeedbackTitle => 'Umpan Balik Haptik';

  @override
  String get hapticFeedbackSubtitle => 'Getar halus pada pilihan, tombol, dan tindakan yang selesai';

  @override
  String get browseOtherAppsDesc => 'Pilih Pengelola File, Google Drive, Galeri...';

  @override
  String get selectAlbum => 'Pilih Album';

  @override
  String get ephemeralPickerDesc => 'Pilih berapa lama penerima dapat melihat atau mendengarkan media ini.';

  @override
  String failedToPickImage(String error) {
    return 'Gagal memilih gambar: $error';
  }

  @override
  String failedToCreateGroup(String error) {
    return 'Gagal membuat grup: $error';
  }

  @override
  String get collabListSubtitle => 'Izinkan orang lain menambahkan resep dan bite ke daftar ini.';

  @override
  String get householdListSubtitle => 'Anggota dapur akan otomatis mendapatkan akses edit.';

  @override
  String get noListsYet => 'Belum ada daftar. Buat daftar pertamamu di atas!';

  @override
  String get creatingAction => 'Membuat...';

  @override
  String get noFlexibleMealsQueued => 'Tidak ada rencana makan fleksibel dalam antrean. Simpan resep sebagai rencana fleksibel untuk dimasak kapan saja tanpa tanggal tertentu.';

  @override
  String get specificDate => 'Tanggal Tertentu';

  @override
  String get addedToFlexibleQueue => 'Ditambahkan ke antrean masak fleksibel. Kamu bisa menjadwalkan tanggal tertentu kapan saja saat siap.';

  @override
  String get noPantryItemsInStock => 'Tidak ada bahan dapur yang tersedia. Tambahkan bahan ke dapurmu untuk mulai memasak!';

  @override
  String get biteTitle => 'Judul Bite';

  @override
  String get biteCategory => 'Kategori';

  @override
  String get captionAndKitchenTips => 'Keterangan & Tips Dapur';

  @override
  String get captionKitchenTipsHint => 'Bagikan teknik rahasia, substitusi, atau tips memasak untuk Bite ini...';

  @override
  String get uploadVideo => 'Unggah Video';

  @override
  String get uploadVideoSubtitle => 'Rekam atau pilih video dari galeri (Maks. 3 menit)';

  @override
  String get videoSelected => 'Video Dipilih';

  @override
  String get attachedRecipe => 'Resep Tertaut';

  @override
  String get linkStructuredRecipe => 'Tautkan Resep Terstruktur';

  @override
  String get linkRecipeExplanation => 'Memungkinkan penonton memasak, berbelanja bahan, dan mengikuti langkah resep';

  @override
  String get upgradeAdFree => 'Tingkatkan untuk Pengalaman Bebas Iklan';

  @override
  String get switchedBadge => 'DIGANTI';

  @override
  String get swappableBadge => 'BISA DIGANTI';

  @override
  String originallyWithIngredient(String name) {
    return 'Semula: $name';
  }

  @override
  String get costDriversSubtitle => 'Bahan berikut memiliki kontribusi biaya tertinggi. Negosiasi atau substitusi bahan ini berdampak paling besar pada margin.';

  @override
  String costDriversCount(int count) {
    return '$count bahan';
  }

  @override
  String get clearSearch => 'Hapus pencarian';

  @override
  String noSearchResultsForQuery(String query) {
    return 'Tidak ada hasil ditemukan untuk \"$query\"';
  }

  @override
  String get noSearchResultsHint => 'Periksa ejaan atau coba gunakan kata kunci yang lebih umum.';

  @override
  String get searchBitesInitialTitle => 'Jelajahi Slera Bites';

  @override
  String get searchBitesInitialMessage => 'Tonton video masak singkat dan tips dapur dari komunitas.';

  @override
  String get searchCollectionsInitialTitle => 'Jelajahi Koleksi Resep';

  @override
  String get searchCollectionsInitialMessage => 'Temukan rencana makan pilihan, menu pesta, dan buku resep tematik.';

  @override
  String get searchCreatorsInitialTitle => 'Temukan Kreator & Foodie';

  @override
  String get searchCreatorsInitialMessage => 'Cari teman masak, food blogger, dan chef untuk diikuti.';

  @override
  String pantrySearchEmpty(String query) {
    return 'Tidak ada bahan dapur yang cocok dengan \"$query\"';
  }

  @override
  String shoppingSearchEmpty(String query) {
    return 'Tidak ada item belanja yang cocok dengan \"$query\"';
  }

  @override
  String featureTemporarilyUnavailable(String feature) {
    return '$feature sementara tidak tersedia.';
  }

  @override
  String subscriptionUpgradeSuccess(String tier) {
    return 'Berhasil meningkatkan ke $tier!';
  }

  @override
  String get errorMustAgreeTerms => 'Anda harus menyetujui Ketentuan Layanan dan Kebijakan Privasi.';

  @override
  String savedToCollectionNamed(String name) {
    return 'Disimpan ke \"$name\"';
  }

  @override
  String receiptInboxAppliedToast(int count, String storeName) {
    return '$count bahan dari $storeName berhasil ditambahkan!';
  }

  @override
  String get openChat => 'Buka chat';

  @override
  String get highQualitySendingEnabled => 'Pengiriman kualitas tinggi diaktifkan';

  @override
  String get standardCompressionEnabled => 'Kompresi standar diaktifkan';

  @override
  String get photoUnavailable => 'Foto tidak tersedia';

  @override
  String get messageEdited => 'diedit';

  @override
  String get noVoiceNotes => 'Tidak ada pesan suara';

  @override
  String get adminRole => 'Admin';

  @override
  String selectedCount(int count) {
    return 'Dipilih ($count)';
  }

  @override
  String get reactions => 'Reaksi';

  @override
  String get locating => 'Mencari lokasi...';

  @override
  String get noItemsYet => 'Belum ada item';

  @override
  String completedByName(String name) {
    return 'Diselesaikan oleh $name';
  }

  @override
  String get tasksAndItems => 'Tugas & Item';

  @override
  String get setGroupIcon => 'Atur Ikon Grup';

  @override
  String get recentChats => 'Chat Terbaru';

  @override
  String get contactsAndFollowing => 'Kontak & Mengikuti';

  @override
  String get pollAnonymous => 'Anonim';

  @override
  String get pollClosed => 'Ditutup';

  @override
  String stepCurrentOfTotal(int current, int total) {
    return 'Langkah $current dari $total';
  }

  @override
  String get errorPlayingVideo => 'Gagal memutar video';

  @override
  String get listCollaboratorsDescription => 'Orang yang dapat menambah dan menghapus resep & bites di daftar ini.';

  @override
  String get privateList => 'Daftar Pribadi';

  @override
  String get sharedLabel => 'Dibagikan';

  @override
  String get flexibleAnytime => 'Fleksibel (Kapan saja)';

  @override
  String get flexiblePlansCookAnytime => 'Rencana Fleksibel (Masak Kapan Saja)';

  @override
  String matchesYourRestrictions(String violations) {
    return 'Sesuai dengan batasan Anda: $violations';
  }

  @override
  String get commonAlternatives => 'Alternatif umum:';

  @override
  String get presetBatchScale => 'Preset Skala Batch:';

  @override
  String priceChangePercent(String percent) {
    return 'Perubahan: $percent%';
  }

  @override
  String priceComparisonLabel(String baseline, String entered, String unit) {
    return 'Rata-rata: $baseline ➔ Baru: $entered / $unit';
  }

  @override
  String get unableToLoadReviews => 'Gagal memuat ulasan. Periksa indeks database.';

  @override
  String cookedCountTimes(int count) {
    return 'Memasak ini $count kali';
  }

  @override
  String get failedToLoadVideoFeed => 'Gagal memuat feed video';

  @override
  String get createRecipeOrSearchToLink => 'Buat resep terlebih dahulu atau cari resep yang ada untuk ditautkan ke Bite Anda.';

  @override
  String get consumeAction => 'Konsumsi';

  @override
  String get addToCartAction => 'Tambah ke Keranjang';

  @override
  String regionalPriceAdjustment(String regionName, int discount) {
    return 'Harga Regional untuk $regionName (Penyesuaian Daya Beli $discount%)';
  }

  @override
  String everythingIncludedInTier(String tier) {
    return 'Semua fitur termasuk dalam $tier';
  }

  @override
  String get riskFreeCancelAnytime => 'Bebas risiko. Batalkan kapan saja di App Store atau Google Play.';

  @override
  String addedByAuthor(String authorName) {
    return 'Ditambahkan oleh $authorName';
  }

  @override
  String get errorDisplayingSection => 'Terjadi kesalahan saat menampilkan bagian ini.';

  @override
  String attachMediaCount(int count, String mediaType) {
    return 'Lampirkan $count $mediaType';
  }

  @override
  String pantryContextCount(int count) {
    return 'Konteks Dapur ($count bahan)';
  }

  @override
  String totalAmount(String amount) {
    return 'Total: $amount';
  }

  @override
  String startTimeLabel(String time) {
    return 'Mulai: $time';
  }

  @override
  String endTimeLabel(String time) {
    return 'Selesai: $time';
  }

  @override
  String barcodeLabel(String barcode) {
    return 'Barcode: $barcode';
  }

  @override
  String typeLabel(String type) {
    return 'Tipe: $type';
  }

  @override
  String errorWithDetails(String error) {
    return 'Error: $error';
  }

  @override
  String effectiveDatePrefix(String date) {
    return 'Tanggal Berlaku: $date';
  }

  @override
  String get groupLabel => 'Grup';

  @override
  String participantsCount(int count) {
    return 'Peserta ($count)';
  }

  @override
  String get noRecipesAvailable => 'Belum ada resep tersedia';

  @override
  String get shoppingTripTitle => 'Riwayat Belanja';

  @override
  String get sendInHighQuality => 'Kirim Kualitas Tinggi';

  @override
  String get highQualityActive => 'Kualitas Tinggi (Aktif)';

  @override
  String get enableSharing => 'Aktifkan berbagi';

  @override
  String get disableSharing => 'Nonaktifkan berbagi';

  @override
  String get paywallFeatureAiCredits => '⚡ Slera Sparks Bulanan untuk Impor & Chef AI';

  @override
  String get paywallFeatureAdFree => '🚫 100% Bebas Iklan & Panduan Memasak';

  @override
  String get paywallFeatureHousehold => '👨‍👩‍👧 Dapur Bersama & Penggabungan Sparks';

  @override
  String get paywallFeaturePriceRadar => '📊 Radar Harga Keranjang Belanja Real-Time';

  @override
  String get paywallFeatureVoicePantry => '🎙️ Asisten Suara Stok Dapur & Belanja';

  @override
  String get paywallFeatureOfflineCache => '📥 Simpan Resep Offline Tanpa Batas';

  @override
  String attachSelectedItems(int count) {
    return 'Lampirkan $count item';
  }

  @override
  String privacyPolicyContact(String email) {
    return 'Untuk pertanyaan, hubungi: $email';
  }

  @override
  String get simulateScan => 'Simulasi Pindai';

  @override
  String get scannerActive => 'PEMINDAI AKTIF';

  @override
  String get barcodeScannerSimulationMode => 'Pemindai Barcode (Mode Simulasi)';

  @override
  String get simulateScannedProduct => 'Simulasi Produk Terpindai';

  @override
  String get viewOnceOption => '1x Sekali Lihat';

  @override
  String secondsTimerOption(int seconds) {
    return 'Timer $seconds Detik';
  }

  @override
  String get alarmFinishedBanner => '🔔 ALARM SELESAI!';

  @override
  String get addOneMinuteAction => '+1m';

  @override
  String get addShoppingAction => '+ Belanja';

  @override
  String get cookableNow100 => '100% Siap Dimasak';

  @override
  String pantryMatchNeedsItems(int pct, int count) {
    return '$pct% Cocok • Butuh $count item';
  }

  @override
  String get searchEmoji => 'Cari emoji';

  @override
  String get stickers => 'Stiker';

  @override
  String get addSticker => 'Tambah Stiker';

  @override
  String get customStickers => 'Stiker Kustom';

  @override
  String get searchStickers => 'Cari stiker';

  @override
  String get gifs => 'GIF';

  @override
  String get searchGifs => 'Cari GIF';

  @override
  String get savedGifs => 'GIF Tersimpan';

  @override
  String get emojiTab => 'Emoji';

  @override
  String get emojiCatRecent => 'Terbaru';

  @override
  String get emojiCatFavorites => 'Favorit';

  @override
  String get emojiCatSmileys => 'Senyuman & Orang';

  @override
  String get emojiCatGestures => 'Gerakan & Tubuh';

  @override
  String get emojiCatFood => 'Makanan & Minuman';

  @override
  String get emojiCatAnimals => 'Hewan & Alam';

  @override
  String get emojiCatActivities => 'Aktivitas';

  @override
  String get emojiCatTravel => 'Perjalanan & Tempat';

  @override
  String get emojiCatObjects => 'Objek & Simbol';

  @override
  String get emojiEmptyFavorites => 'Tekan lama emoji untuk menambahkan ke Favorit';

  @override
  String get emojiEmptyRecent => 'Belum ada emoji yang baru digunakan';

  @override
  String get emojiNoResults => 'Emoji tidak ditemukan';

  @override
  String get stickerAllPacks => 'Semua Paket';

  @override
  String stickerMyStickersCount(int count) {
    return 'Stiker Saya ($count)';
  }

  @override
  String get stickerEmptyFavorites => 'Tekan lama stiker untuk memfavoritkan';

  @override
  String get stickerEmptyRecent => 'Belum ada stiker terbaru';

  @override
  String get stickerNoResults => 'Stiker tidak ditemukan';

  @override
  String get stickerAddedToast => 'Stiker kustom ditambahkan';

  @override
  String get stickerRemovedFromFavorites => 'Dihapus dari Favorit';

  @override
  String get stickerAddedToFavorites => 'Ditambahkan ke Favorit';

  @override
  String get stickerRemoveAction => 'Hapus dari Favorit';

  @override
  String get stickerAddFavoriteAction => 'Tambah ke Favorit';

  @override
  String get stickerDeleteCustomAction => 'Hapus Stiker Kustom';

  @override
  String get stickerSendAction => 'Kirim Stiker';

  @override
  String get gifTrending => 'Tren';

  @override
  String get gifCatCooking => 'Memasak';

  @override
  String get gifCatFood => 'Makanan';

  @override
  String get gifCatReaction => 'Reaksi';

  @override
  String get gifCatCelebration => 'Perayaan';

  @override
  String get gifEmptySaved => 'Tekan lama GIF untuk menyimpannya';

  @override
  String get gifEmptyRecent => 'Belum ada GIF terbaru';

  @override
  String get gifNoResults => 'GIF tidak ditemukan';

  @override
  String get gifRemovedFromSaved => 'Dihapus dari GIF Tersimpan';

  @override
  String get gifAddedToSaved => 'Disimpan ke GIF';

  @override
  String get gifUnsaveAction => 'Hapus dari GIF Tersimpan';

  @override
  String get gifSaveAction => 'Simpan GIF';

  @override
  String get gifSendAction => 'Kirim GIF';

  @override
  String get gifBadgeLabel => 'GIF';

  @override
  String get chatCookingActivity => 'Aktivitas Memasak';

  @override
  String get chatGroceryTrip => 'Belanja Dapur';

  @override
  String get chatPollMultipleChoice => 'Pilihan ganda';

  @override
  String get chatPollSingleChoice => 'Pilihan tunggal';

  @override
  String get chatOpenInMaps => 'Buka di Peta';

  @override
  String get chatSharedRecipe => 'Resep Dibagikan';

  @override
  String get chatViewRecipe => 'Lihat Resep';

  @override
  String get chatVoiceMessage => 'Pesan Suara';

  @override
  String chatPantryLocation(String location) {
    return 'Lokasi: $location';
  }

  @override
  String chatExpiresOn(String date) {
    return 'Kedaluwarsa $date';
  }

  @override
  String get chatExpired => 'Kedaluwarsa';

  @override
  String get chatExpiresInDay => 'Kedaluwarsa dalam 1 hari';

  @override
  String chatExpiresInDays(int days) {
    return 'Kedaluwarsa dalam $days hari';
  }

  @override
  String get pantryChefNewChat => 'Obrolan Baru';

  @override
  String pantryChefSelectAll(int count) {
    return 'Semua ($count)';
  }

  @override
  String pantryChefSelectedCount(int selected, int total) {
    return '$selected dari $total dipilih';
  }

  @override
  String get pantryChefPersonalizationOn => 'Profil aktif';

  @override
  String get pantryChefPersonalizationOff => 'Mode tamu';

  @override
  String pantryChefPersonalizationSummary(String summary) {
    return 'Mengikuti $summary';
  }

  @override
  String pantryChefPersonalizationServings(int count) {
    return '$count porsi';
  }

  @override
  String get pantryChefQuickQuickLabel => 'Cepat < 15m';

  @override
  String get pantryChefQuickQuickPrompt => 'Sarankan resep cepat di bawah 15 menit menggunakan bahan saya.';

  @override
  String get pantryChefQuickComfortLabel => 'Masakan Hangat';

  @override
  String get pantryChefQuickComfortPrompt => 'Buatkan resep masakan rumahan yang hangat dan nyaman dari bahan saya.';

  @override
  String get pantryChefQuickProteinLabel => 'Tinggi Protein';

  @override
  String get pantryChefQuickProteinPrompt => 'Buatkan resep tinggi protein yang mengutamakan bahan saya.';

  @override
  String get pantryChefQuickBreakfastLabel => 'Sarapan';

  @override
  String get pantryChefQuickBreakfastPrompt => 'Sarankan resep sarapan praktis dan lezat dari bahan saya.';

  @override
  String get pantryChefTweakFaster => 'Lebih Cepat';

  @override
  String get pantryChefTweakFasterPrompt => 'Ubah resep ini agar waktu memasak lebih singkat dan langkah lebih ringkas.';

  @override
  String get pantryChefTweakHealthier => 'Lebih Sehat';

  @override
  String get pantryChefTweakHealthierPrompt => 'Ubah resep ini agar lebih sehat dan ringan tanpa mengurangi rasa.';

  @override
  String get pantryChefTweakSpicier => 'Lebih Pedas';

  @override
  String get pantryChefTweakSpicierPrompt => 'Ubah resep ini agar cita rasanya lebih pedas dan seimbang.';

  @override
  String get pantryChefTweakSimpler => 'Lebih Simpel';

  @override
  String get pantryChefTweakSimplerPrompt => 'Sederhanakan resep ini dengan lebih sedikit bahan dan alat masak minimal.';

  @override
  String get pantryChefConfirmAndSave => 'Konfirmasi & Simpan Resep';

  @override
  String get pantryChefSavedPersonalBadge => 'Resep Pribadi Tersimpan';

  @override
  String get pantryChefSavedPersonalHint => 'Disimpan pribadi di resep Anda. Bisa diedit kapan saja atau langsung dimasak.';

  @override
  String get pantryChefReplyToTweakHint => 'Balas untuk ubah resep (mis. ganti bahan, atur porsi)...';

  @override
  String get pantryChefEmptyPantryStrictHint => 'Stok dapur kosong. Tambah bahan atau pindah ke mode Fleksibel.';

  @override
  String get pantryChefExpiringTag => 'Segera Habis';

  @override
  String recipeImportCreditHint(int cost) {
    return 'Memakai $cost Spark untuk menyusun bahan dan langkah';
  }

  @override
  String get billingUnavailableError => 'Pembayaran toko tidak tersedia di perangkat ini.';

  @override
  String get subscriptionVerifyFailed => 'Gagal memverifikasi pembelian Anda. Silakan coba lagi.';

  @override
  String get browseAsGuest => 'Jelajahi sebagai Tamu';

  @override
  String get guestSignInAction => 'Masuk / Buat Akun';

  @override
  String get guestProfileDescription => 'Masuk gratis untuk menyimpan resep, menyinkronkan dapur & daftar belanja, serta mendapatkan Slera Sparks bulanan.';

  @override
  String get guestActionRequiresSignIn => 'Masuk gratis untuk menyimpan resep, pindai struk, atau gunakan Slera Sparks.';

  @override
  String get recipeTabIngredients => 'Bahan';

  @override
  String get recipeTabSteps => 'Langkah';

  @override
  String get videoPlayTooltip => 'Putar';

  @override
  String get videoPauseTooltip => 'Jeda';

  @override
  String get videoReplayTooltip => 'Ulangi';

  @override
  String get videoLoopOnTooltip => 'Putar Ulang: Aktif';

  @override
  String get videoLoopOffTooltip => 'Putar Ulang: Mati';

  @override
  String get videoMuteTooltip => 'Bisukan';

  @override
  String get videoUnmuteTooltip => 'Bunyikan';

  @override
  String get videoSeekBackTooltip => 'Mundur 5 detik';

  @override
  String get videoSeekForwardTooltip => 'Maju 5 detik';

  @override
  String get pipExpandTooltip => 'Perbesar video';

  @override
  String get pipCollapseTooltip => 'Perkecil video';

  @override
  String get cookingVideoExpandTooltip => 'Perbesar video';

  @override
  String get cookingVideoCollapseTooltip => 'Perkecil video';

  @override
  String get emptyListTitle => 'Belum Ada Isi di Daftar Ini';

  @override
  String get emptyListSubtitle => 'Tambahkan resep atau video bite ke daftar ini untuk melihatnya di sini.';

  @override
  String get profileUserNoRecipesTitle => 'Belum ada resep yang dibagikan';

  @override
  String get profileUserNoRecipesBody => 'Koki ini belum mempublikasikan resep.';

  @override
  String get chatMediaTab => 'Media';

  @override
  String get chatFilesTab => 'File';

  @override
  String get pasteLink => 'Tempel tautan';

  @override
  String get clipboardEmpty => 'Clipboard kosong';

  @override
  String multiRecipeFoundCount(int count) {
    return 'Ditemukan $count resep';
  }

  @override
  String importAllRecipes(int count) {
    return 'Impor Semua ($count)';
  }

  @override
  String importedRecipesCount(int count) {
    return 'Berhasil mengimpor $count resep';
  }

  @override
  String get discardChangesTitle => 'Buang perubahan?';

  @override
  String get discardChangesMessage => 'Perubahan yang belum disimpan akan hilang.';

  @override
  String get discardChangesAction => 'Buang';

  @override
  String get clearDraftConfirmation => 'Hapus draf resep yang tersimpan?';

  @override
  String get visibilityLabel => 'Visibilitas';

  @override
  String get visibilityPublic => 'Publik';

  @override
  String get visibilityPublicSubtitle => 'Dapat dilihat semua orang di Slera';

  @override
  String get visibilityPrivate => 'Pribadi';

  @override
  String get visibilityPrivateSubtitle => 'Hanya dapat dilihat oleh Anda';

  @override
  String get visibilityDraft => 'Draf';

  @override
  String get visibilityDraftSubtitle => 'Disimpan sebagai draf sementara';

  @override
  String get visibilityShared => 'Dibagikan';

  @override
  String get visibilitySharedSubtitle => 'Dapat dilihat oleh Anda dan kolaborator';

  @override
  String get changeVisibility => 'Ubah visibilitas';

  @override
  String get visibilityUpdated => 'Visibilitas diperbarui';

  @override
  String get importedRecipeVisibilityHint => 'Resep impor tetap pribadi atau draf untuk menghormati pembuat aslinya.';

  @override
  String get publicList => 'Daftar Publik';

  @override
  String viewRepliesCount(int count) {
    return 'Lihat $count balasan';
  }

  @override
  String get textBatchAddTitle => 'Tambah Banyak via Teks';

  @override
  String get textBatchAddSubtitle => 'Ketik atau tempel banyak bahan sekaligus';

  @override
  String get textBatchInputLabel => 'Daftar bahan';

  @override
  String get textBatchInputHint => 'Satu bahan per baris atau pisahkan dengan koma\ncth. 2 kg beras, 12 butir telur\n500g dada ayam';

  @override
  String get textBatchPasteClipboard => 'Tempel';

  @override
  String textBatchParsedCount(int count) {
    return '$count bahan terdeteksi';
  }

  @override
  String get batchReviewSourceText => 'Teks';

  @override
  String get guestKitchenDescription => 'Masuk gratis untuk mencatat dapur, sinkronisasi daftar belanja, dan membuka fitur dapur AI.';

  @override
  String get guestActivityDescription => 'Masuk gratis untuk melihat riwayat masak, rencana makan, dan statistik dapur bulanan.';

  @override
  String get guestChatDescription => 'Masuk gratis untuk mengirim pesan, berbagi resep, dan membuat obrolan grup.';

  @override
  String get paywallCurrentlySubscribed => 'Paket Aktif Saat Ini';

  @override
  String get paywallSubscribeNow => 'Berlangganan Sekarang';

  @override
  String paywallStartFreeTrial(String period) {
    return 'Mulai Uji Coba Gratis $period';
  }

  @override
  String paywallPerMonthEquivalent(String price) {
    return '$price/bln';
  }

  @override
  String get paywallStorePricingUnavailable => 'Harga resmi toko aplikasi belum tersedia di perangkat ini. Coba muat ulang atau periksa akun toko Anda.';

  @override
  String get paywallDebugPreviewPricesNotice => 'Menampilkan harga pratinjau debug karena produk toko belum dimuat.';

  @override
  String get paywallCreditPacksTitle => 'Butuh Slera Sparks Tambahan?';

  @override
  String get paywallCreditPacksSubtitle => 'Paket Spark sekali beli tidak kedaluwarsa dan dapat dipakai di paket mana pun.';

  @override
  String get paywallPopularPayAsYouGoBadge => 'Bayar sesuai pakai';

  @override
  String paywallCreditPackTitle(int credits) {
    return '+$credits Slera Sparks';
  }

  @override
  String paywallCreditPackPurchased(int credits) {
    return '+$credits Slera Sparks tambahan berhasil masuk!';
  }

  @override
  String get paywallBuyPackAction => 'Beli';

  @override
  String get paywallAutoRenewDisclosure => 'Langganan diperpanjang otomatis kecuali dibatalkan minimal 24 jam sebelum periode berakhir di pengaturan App Store atau Google Play.';

  @override
  String aiCreditBonusRemaining(int bonus) {
    return '$bonus bonus Sparks akumulasi';
  }

  @override
  String get subscriptionStatusActive => 'Aktif';

  @override
  String subscriptionStatusCanceled(String date) {
    return 'Dibatalkan • aktif hingga $date';
  }

  @override
  String get subscriptionStatusGracePeriod => 'Masalah pembayaran • perbarui metode bayar agar akses tetap aktif';

  @override
  String get subscriptionStatusExpired => 'Kedaluwarsa';

  @override
  String get subscriptionStatusRevoked => 'Dicabut / Dikembalikan';

  @override
  String get billingBuyCreditPacksCta => 'Beli Paket Slera Sparks';

  @override
  String get recipeImportSocialFallbackTitle => 'Kreator membagikan resep di dalam video';

  @override
  String get recipeImportSocialFallbackBody => 'Lampirkan video tersimpan atau screenshot resep — Slera mengekstrak bahan & langkah secara privat lalu langsung menghapus medianya (Sparks tidak dipotong).';

  @override
  String get recipeImportUploadVideoAction => 'Unggah Video';

  @override
  String get recipeImportUploadScreenshotsAction => 'Unggah Screenshot';

  @override
  String get recipeImportPasteCaptionAction => 'Tempel Caption';

  @override
  String rewardedAdEarnCreditsCta(int credits) {
    return 'Tonton iklan (+$credits Spark)';
  }

  @override
  String rewardedAdRemainingToday(int remaining, int cap) {
    return 'Sisa $remaining dari $cap iklan bonus hari ini';
  }

  @override
  String rewardedAdDailyCapReached(int cap) {
    return 'Batas iklan bonus harian tercapai ($cap/hari). Reset 00:00 UTC.';
  }

  @override
  String rewardedAdMonthlyCapReached(int cap) {
    return 'Batas iklan bonus bulanan tercapai ($cap/bulan). Reset bulan depan.';
  }

  @override
  String rewardedAdVerifyingReward(int credits) {
    return 'Iklan selesai! Memverifikasi +$credits Spark...';
  }

  @override
  String get rewardedAdUnavailable => 'Iklan berhadiah belum siap. Coba beberapa saat lagi.';

  @override
  String get rewardedAdOptInHint => 'Iklan berhadiah opsional tidak pernah mengganggu proses memasak dan menambah bonus Sparks akumulasi.';

  @override
  String get watchOnTikTok => 'Tonton di TikTok';

  @override
  String get watchOnInstagram => 'Tonton di Instagram';

  @override
  String get openOriginalVideo => 'Asli';

  @override
  String get socialEmbedFallbackHint => 'Postingan ini tidak dapat disematkan langsung di sini. Buka di platform aslinya untuk mengikuti langkahnya.';

  @override
  String get copyFullShoppingList => 'Salin semua daftar';

  @override
  String get groceryStoreRegionalHint => 'Toko ditampilkan sesuai wilayahmu. Kamu selalu bisa menyalin seluruh daftar.';

  @override
  String get measurementSystemAuto => 'Otomatis';

  @override
  String get measurementSystemMetric => 'Metrik';

  @override
  String get measurementSystemImperial => 'Imperial (US)';

  @override
  String get onboardingKitchenStaplesTitle => 'Isi bahan dasar dapurmu';

  @override
  String get onboardingKitchenStaplesSubtitle => 'Pilih bahan pokok yang biasa ada di rumahmu — langsung kami tambahkan ke Pantri.';

  @override
  String get onboardingShareTipTitle => 'Tips cepat: Bagikan resep dari mana saja';

  @override
  String get onboardingShareTipBody => 'Ketuk Bagikan di TikTok, Instagram, atau YouTube lalu pilih Slera untuk mengimpor bahan dan langkah memasak dengan rapi.';

  @override
  String get onboardingQuickSetupTitle => 'Sesuaikan Slera untukmu';

  @override
  String get onboardingQuickSetupSubtitle => 'Pilih wilayah dan preferensi makananmu. Kamu bisa mengatur detail lainnya kapan saja di Pengaturan.';

  @override
  String get onboardingQuickRegionLabel => 'Negara / Wilayah';

  @override
  String get onboardingQuickDietaryLabel => 'Diet & Alergi (opsional)';

  @override
  String get homeImportCta => 'Impor';

  @override
  String get homePantryRescueTitle => 'Pakai segera';

  @override
  String get homePantryRescueReadyTitle => 'Siap dimasak';

  @override
  String homePantryRescueExpiringHint(String ingredient) {
    return '$ingredient segera kedaluwarsa';
  }

  @override
  String homePantryRescueAddMissing(int count) {
    return 'Tambah $count kurang';
  }

  @override
  String get homePantryRescueCookNow => 'Masak sekarang';

  @override
  String ingredientMarkedInStock(String ingredient) {
    return '$ingredient ditandai ada di pantri';
  }

  @override
  String ingredientMarkedOutOfStock(String ingredient) {
    return '$ingredient ditandai habis';
  }

  @override
  String get ingredientTogglePantryTooltip => 'Ketuk untuk ubah stok pantri';

  @override
  String get receiptSourceSheetTitle => 'Pindai struk';

  @override
  String get receiptSourceCameraTitle => 'Ambil foto';

  @override
  String get receiptSourceCameraSubtitle => 'Foto struk belanja kertas';

  @override
  String get receiptSourceGalleryTitle => 'Pilih dari galeri';

  @override
  String get receiptSourceGallerySubtitle => 'Impor tangkapan layar e-struk (Astro, Tokopedia, GrabMart, dll.)';

  @override
  String get guestKitchenHeroTitle => 'Dapurmu, berjalan otomatis';

  @override
  String get guestKitchenFeaturePantryTitle => 'Pantri tanpa ribet';

  @override
  String get guestKitchenFeaturePantryDesc => 'Pantau stok bahan dan dapatkan pengingat sebelum bahan segar kedaluwarsa.';

  @override
  String get guestKitchenFeatureShoppingTitle => 'Daftar Belanja 1-ketuk';

  @override
  String get guestKitchenFeatureShoppingDesc => 'Kirim bahan resep yang kurang langsung ke daftar belanja bersama.';

  @override
  String get guestKitchenFeatureReceiptTitle => 'Pemindai Struk & E-Struk';

  @override
  String get guestKitchenFeatureReceiptDesc => 'Foto struk atau e-struk untuk mencatat stok dan harga pribadimu.';

  @override
  String recipeImportVideoTooLarge(int maxMb) {
    return 'Ukuran video terlalu besar (maks $maxMb MB). Pilih klip yang lebih singkat.';
  }

  @override
  String recipeCostPersonalPriceHint(String currency) {
    return 'Harga diambil dari struk & pantrimu. Pindai struk atau buat estimasi dalam $currency di bawah.';
  }

  @override
  String get storeTescoDesc => 'Belanja supermarket Inggris';

  @override
  String get storeAmazonUkDesc => 'Belanja Amazon Fresh UK';

  @override
  String get storeCarrefourDesc => 'Belanja supermarket Eropa';

  @override
  String get storeAmazonEuDesc => 'Belanja bahan makanan Amazon';

  @override
  String get storeWoolworthsDesc => 'Belanja supermarket Australia';

  @override
  String get storeColesDesc => 'Belanja supermarket Australia';

  @override
  String get plates => 'Postingan';

  @override
  String get plateSingular => 'Postingan';

  @override
  String get shareYourPlateTitle => 'Postingan Baru';

  @override
  String get shareYourPlateSubtitle => 'Tanya resep, bagikan foto masakan, atau beri rating hasil masakmu.';

  @override
  String get plateCaptionHint => 'Gimana hasil masakannya?';

  @override
  String get plateTweakNoteLabel => 'Penyesuaianku (opsional)';

  @override
  String get plateTweakNoteHint => 'cth. Kurangi gula, tambah cabai, pakai air fryer';

  @override
  String get plateVisibilityPublic => 'Publik';

  @override
  String get plateVisibilityPrivate => 'Hanya saya';

  @override
  String get plateAddPhoto => 'Tambah foto masakan';

  @override
  String get platePostAction => 'Posting';

  @override
  String get platePostedSuccess => 'Postingan dibagikan!';

  @override
  String get plateDeletedSuccess => 'Postingan dihapus';

  @override
  String plateCookedRecipeLabel(String recipeTitle) {
    return 'Memasak $recipeTitle';
  }

  @override
  String get plateCookThisAction => 'Masak ini';

  @override
  String get plateTweakPrefix => 'Modifikasi';

  @override
  String get plateEmptySelfTitle => 'Belum ada postingan';

  @override
  String get plateEmptySelfSubtitle => 'Bagikan masakanmu, tanya resep, atau tulis tips dapur.';

  @override
  String get plateEmptyOtherSubtitle => 'Belum ada postingan publik.';

  @override
  String get homeFeedForYou => 'Untuk Anda';

  @override
  String get homeFeedFollowing => 'Mengikuti';

  @override
  String get homeFollowingEmptyTitle => 'Belum ada resep atau postingan dari koki yang diikuti';

  @override
  String get homeFollowingEmptySubtitle => 'Ikuti koki rumahan dan kreator untuk melihat resep dan postingan mereka di sini.';

  @override
  String get homeFollowingGuestSubtitle => 'Masuk untuk mengikuti kreator dan teman serta melihat apa yang mereka masak.';

  @override
  String get homeFollowingDiscoverAction => 'Jelajahi Untuk Anda';

  @override
  String get homePlatesSectionTitle => 'Jurnal Masak & Sajian Teman';

  @override
  String get showMore => 'Selengkapnya';

  @override
  String get showLess => 'Lebih sedikit';

  @override
  String get seeTranslation => 'Lihat terjemahan';

  @override
  String get seeOriginal => 'Lihat asli';

  @override
  String get translatingText => 'Menerjemahkan...';

  @override
  String get importFromPhoto => 'Dari foto';

  @override
  String get repostRecipeAction => 'Repost';

  @override
  String get quoteWithPlateAction => 'Kutip dalam Postingan';

  @override
  String get sharePlateAction => 'Bagikan postingan';

  @override
  String get plateAddPhotos => 'Tambah foto (opsional)';

  @override
  String get plateEditTitle => 'Edit Postingan';

  @override
  String get plateRatingsAndPlates => 'Postingan & Ulasan';

  @override
  String get noPlatesYet => 'Belum ada postingan atau ulasan';

  @override
  String get beFirstToPostPlate => 'Jadilah yang pertama membagikan postingan atau ulasan untuk resep ini.';

  @override
  String get homeFilterRecipes => 'Resep';

  @override
  String get homeFilterPosts => 'Postingan';

  @override
  String get createNewPost => 'Postingan Baru';

  @override
  String get postComposerHint => 'Tanya resep, bagikan hasil masakmu, atau tulis tips...';

  @override
  String get postAttachRecipe => 'Lampirkan resep';

  @override
  String get postAddRating => 'Tambah rating bintang';

  @override
  String get commentAttachRecipe => 'Lampirkan resep';

  @override
  String get commentAttachPhoto => 'Lampirkan foto';

  @override
  String get repostPostSuccess => 'Postingan direpost';

  @override
  String get savedPostsEmptyTitle => 'Belum ada postingan tersimpan';

  @override
  String get savedPostsEmptySubtitle => 'Simpan postingan dan diskusi agar mudah ditemukan lagi.';

  @override
  String homeNudgeTodayPlan(String title) {
    return 'Rencana hari ini: $title';
  }

  @override
  String homeNudgeExpiring(String item) {
    return '$item segera kedaluwarsa — masak hari ini';
  }

  @override
  String ingredientCountLabel(int count) {
    return '$count bahan';
  }

  @override
  String get removeFromSaved => 'Hapus dari simpanan';

  @override
  String get saveToPhotos => 'Simpan ke Galeri Foto';

  @override
  String get copyImage => 'Salin Gambar';

  @override
  String get subscriptionStatusTrialing => 'Uji Coba Plus 14 Hari';

  @override
  String trialDaysRemainingBadge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Sisa $days hari uji coba',
      one: 'Sisa 1 hari uji coba',
      zero: 'Uji coba berakhir hari ini',
    );
    return '$_temp0';
  }

  @override
  String get paywallTrialBannerTitle => 'Anda sedang dalam Uji Coba Plus 14 hari';

  @override
  String paywallTrialBannerSubtitle(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Sisa $days hari — pilih Plus kapan saja untuk kuota AI lebih tinggi.',
      one: 'Sisa 1 hari — lanjutkan Plus untuk kuota AI lebih tinggi.',
      zero: 'Berakhir hari ini — pertahankan akses Plus sebelum kembali ke Free.',
    );
    return '$_temp0';
  }

  @override
  String get paywallKeepPlusCta => 'Lanjutkan Plus setelah uji coba';

  @override
  String get planHighlightPlusFairUse => '120 Sparks / bln · 25 / hari';

  @override
  String get planHighlightProFairUse => '300 Sparks / bln · 50 / hari';

  @override
  String get homeSavedLibraryTitle => 'Kotak Resep Anda';

  @override
  String get homeSavedLibrarySubtitle => 'Resep tersimpan & impor pribadi, selalu siap';

  @override
  String get homeSavedLibraryEmpty => 'Simpan atau impor resep pertama atau cadangan Paprika Anda di sini.';

  @override
  String get homeSocialSectionTitle => 'Jurnal Masak & Sajian Teman';

  @override
  String repeatCookBannerTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Anda sudah masak ini $count kali',
      one: 'Anda sudah masak ini 1 kali',
    );
    return '$_temp0';
  }

  @override
  String repeatCookLastTweakLabel(String note) {
    return 'Catatan ubahan terakhir: $note';
  }

  @override
  String get repeatCookNoTweakNote => 'Belum ada catatan ubahan — catat penyesuaian berikutnya saat masak lagi.';

  @override
  String repeatCookRatingLabel(String rating) {
    return 'Rating Anda: $rating/5';
  }

  @override
  String get repeatCookLogAgainAction => 'Catat Masak';

  @override
  String get importBackupButton => 'Impor Cadangan Paprika / JSON (0 Spark)';

  @override
  String get importBackupHint => 'Impor deterministik untuk file .paprikarecipes, .paprikarecipe, atau JSON Slera — tersimpan privat dengan 0 Spark.';

  @override
  String importBackupSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resep privat berhasil diimpor dengan 0 Spark',
      one: '1 resep privat berhasil diimpor dengan 0 Spark',
    );
    return '$_temp0';
  }

  @override
  String get importBackupEmptyError => 'Tidak ditemukan resep valid dalam file cadangan tersebut.';

  @override
  String get exportLibraryTitle => 'Ekspor & Cadangkan Resep 1-Ketuk (0 Spark)';

  @override
  String get exportLibrarySubtitle => 'Ekspor resep buatan, simpanan, dan impor pribadi Anda sebagai JSON atau Markdown portabel.';

  @override
  String get exportAsJsonAction => 'Ekspor JSON';

  @override
  String get exportAsMarkdownAction => 'Ekspor Markdown';

  @override
  String get exportRecipeAction => 'Ekspor Resep (JSON / MD)';

  @override
  String get exportEmptyLibraryError => 'Tambahkan atau simpan minimal satu resep sebelum mengekspor.';

  @override
  String exportSuccessToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ekspor $count resep siap dibagikan',
      one: 'Ekspor 1 resep siap dibagikan',
    );
    return '$_temp0';
  }

  @override
  String get storeInstacartMultiItemDesc => 'Keranjang resep multi-item Instacart';

  @override
  String shoppingCartOpeningMultiItem(String platform) {
    return 'Membuka $platform dengan daftar lengkap Anda';
  }

  @override
  String get shoppingInStoreMode => 'Di Toko';

  @override
  String get shoppingInCartSection => 'Di Keranjang';

  @override
  String get shoppingLogPriceShort => '+ Harga';

  @override
  String get shoppingCapturePriceAction => 'Catat harga aktual';

  @override
  String get shoppingActualPriceTitle => 'Catat Harga Aktual';

  @override
  String get shoppingActualPriceLabel => 'Harga aktual dibayar';

  @override
  String get shoppingActualPriceInvalid => 'Masukkan harga valid lebih dari 0';

  @override
  String get shoppingStoreNameOptionalLabel => 'Nama toko (opsional)';

  @override
  String get shoppingStoreNameHint => 'cth. Superindo, Pasar Modern';

  @override
  String get shoppingSaveAndCheckOff => 'Simpan & Centang';

  @override
  String shoppingPriceCapturedToast(String item) {
    return 'Harga disimpan dan $item dicentang';
  }

  @override
  String get shareCookCardAction => 'Bagikan Kartu Masak 9:16';

  @override
  String get cookCardPreviewTitle => 'Kartu Masak Slera';

  @override
  String get cookCardShareStoryAction => 'Bagikan Kartu Story';

  @override
  String get cookCardShareLinkAction => 'Bagikan Tautan';

  @override
  String cookCardPerServingCost(String cost) {
    return '$cost/porsi';
  }

  @override
  String cookCardSavingsEstimate(String savings) {
    return 'Est. hemat $savings vs. pesan antar';
  }

  @override
  String get cookCardRescuedIngredients => 'Diselamatkan dari dapur';

  @override
  String get cookCardFooterTagline => 'Lihat. Masak.';

  @override
  String get cookCardExportFailed => 'Gagal membuat gambar Kartu Masak';

  @override
  String get cookCardDownloaded => 'Kartu Masak diunduh';

  @override
  String get kitchenSavingsTitle => 'Bulan Ini di Dapur Anda';

  @override
  String get kitchenSavingsEstimateBadge => 'Estimasi';

  @override
  String kitchenSavingsWithEstimate(int meals, int rescued, String savings) {
    return 'Bulan ini: $meals kali masak · $rescued bahan terselamatkan · Est. hemat $savings vs. pesan antar';
  }

  @override
  String kitchenSavingsNoPriceSummary(int meals, int rescued) {
    return 'Bulan ini: $meals kali masak · $rescued bahan terselamatkan';
  }

  @override
  String get kitchenSavingsTapPricesHint => 'Ketuk harga saat belanja untuk melihat estimasi hemat pesan antar.';

  @override
  String get notePasteIngredients => 'Catat / Tempel Bahan';

  @override
  String get notePasteSteps => 'Catat / Tempel Langkah';

  @override
  String get pasteNoteAction => 'Tempel / Catat';

  @override
  String addedIngredientsFromNotes(int count) {
    return '$count bahan ditambahkan dari catatan';
  }

  @override
  String addedStepsFromNotes(int count) {
    return '$count langkah ditambahkan dari catatan';
  }

  @override
  String get saveToMyRecipes => 'Simpan ke Resep Saya';

  @override
  String get recipeSavedPrivately => 'Resep disimpan secara pribadi ke koleksi Anda';

  @override
  String get deletePostConfirmation => 'Hapus postingan ini secara permanen? Tindakan ini tidak dapat dibatalkan.';

  @override
  String get homeForYouEmptyTitle => 'Belum ada resep komunitas';

  @override
  String get homeForYouEmptySubtitle => 'Impor resep pertama Anda dari tautan atau tempel catatan untuk mulai memasak.';

  @override
  String get guestPantryTitle => 'Pantau Isi Dapur Anda';

  @override
  String get guestShoppingTitle => 'Daftar Belanja Pintar';

  @override
  String get guestActivityTitle => 'Rencana Makan & Statistik';

  @override
  String get guestChatTitle => 'Masak Bersama di Chat';

  @override
  String get guestProfileTitle => 'Profil Memasak Anda';

  @override
  String get exploreTags => 'Jelajahi Tag';

  @override
  String get quickActionsTitle => 'Aksi Cepat';

  @override
  String get pantryReadySummaryTitle => 'Siap dari Dapur';

  @override
  String get pantryReadySummarySubtitle => 'Filter beranda sesuai bahan di dapurmu';

  @override
  String get kitchenSearchShort => 'Cari';

  @override
  String get kitchenAddShort => 'Tambah';

  @override
  String get kitchenAiChefShort => 'Chef AI';

  @override
  String get kitchenToolsShort => 'Alat';

  @override
  String get chatSelectConversationTitle => 'Pilih percakapan';

  @override
  String get chatSelectConversationBody => 'Pilih obrolan di kiri atau mulai pesan baru.';

  @override
  String get landingNavHowItWorks => 'Cara Kerja';

  @override
  String get landingNavKitchen => 'Dapur';

  @override
  String get landingNavPrivacy => 'Privasi';

  @override
  String get landingToggleTheme => 'Ubah tema terang atau gelap';

  @override
  String get landingHeroLine1 => 'Simpan resep dari mana saja, cocokkan isi dapur, lalu masak langkah demi langkah.';

  @override
  String get landingHeroSubtitle => 'Impor resep web gratis lewat Schema.org atau Paprika, cek bahan yang sudah ada di rumah, susun daftar belanja dengan estimasi harga lokal, dan masak bebas iklan lengkap dengan timer serta sinkronisasi keluarga.';

  @override
  String get landingHeroTrust => 'Jelajahi sebagai tamu tanpa akun · Uji coba Plus 14 hari · Tanpa kartu kredit';

  @override
  String get landingStageModeCapture => 'Tangkap';

  @override
  String get landingStageModePantry => 'Dapur';

  @override
  String get landingStageModeCook => 'Masak';

  @override
  String get landingLedgerKicker => 'Alur Dapur Slera';

  @override
  String get landingLedgerTitle => 'Empat langkah nyata dari menemukan resep sampai membereskan stok dapur.';

  @override
  String get landingLedgerSubtitle => 'Dibuat untuk dapur rumah sehari-hari—lengkap dengan stok parsial, peringatan alergi, dan portabilitas penuh.';

  @override
  String get landingLedger1Title => 'Simpan resep tanpa terkunci di aplikasi';

  @override
  String get landingLedger1Body => 'Impor tautan web Schema.org, arsip Paprika, atau cadangan JSON dengan 0 Sparks, terjemahkan resep gratis, ekspor seluruh koleksi ke JSON atau Markdown kapan saja, atau urai video, foto, dan teks mentah dengan AI.';

  @override
  String get landingLedger2Title => 'Catatan dapur yang jujur saat stok tidak pasti';

  @override
  String get landingLedger2Body => 'Isi stok lewat bahan awal, rekam suara gratis, tempel teks, pindai barcode, input manual, atau OCR struk—lengkap dengan pengingat kedaluwarsa, tingkat keyakinan stok, dan peringatan alergi sebelum memasak.';

  @override
  String get landingLedger3Title => 'Daftar belanja otomatis & estimasi harga lokal';

  @override
  String get landingLedger3Body => 'Gabungkan kekurangan bahan dari rencana masak, lihat perkiraan biaya dari catatan hargamu sendiri, salin atau buka di toko lokal, lalu pindahkan belanjaan yang sudah dibeli langsung ke dapur.';

  @override
  String get landingLedger4Title => 'Mode Masak bebas iklan & sinkronisasi rumah tangga';

  @override
  String get landingLedger4Body => 'Masak dengan video langkah, timer, perintah suara, ubah satuan Metrik/Imperial, catatan penyesuaian ulang, tinjauan pengurangan stok dengan Batal, riwayat Sajian (Plates), serta dapur, belanja, kalender, dan chat resep bersama.';

  @override
  String get landingSparksKicker => 'Transparansi Slera Sparks';

  @override
  String get landingSparksTitle => 'Memori dapur inti selalu 0 Sparks.';

  @override
  String get landingSparksSubtitle => 'Sparks hanya menghitung penguraian AI yang berat—tidak pernah menahan resep tersimpan, cadangan data, atau mode memasak.';

  @override
  String get landingSparksFreeHeader => 'Selalu 0 Sparks (Gratis selamanya)';

  @override
  String get landingSparksFreeItems => 'Resep manual · Impor web Schema.org · Impor Paprika & JSON · Ekspor JSON/Markdown 1 ketuk · Terjemahan resep · Suara, barcode & dapur manual · Daftar belanja · Mode Masak bebas iklan';

  @override
  String get landingSparksPaidHeader => '1–2 Sparks (Penguraian AI & OCR)';

  @override
  String get landingSparksPaidItems => '1 Spark: impor web/teks/foto tidak terstruktur, OCR struk, adaptasi diet, estimasi harga, saran masak isi dapur, penyelamat rasa · 2 Sparks: impor video TikTok/Reels/Shorts';

  @override
  String get landingTierFreeTitle => 'Gratis + Uji coba Plus 14 hari';

  @override
  String get landingTierFreeBody => '1 akun · 1 dapur · 15 Sparks bulanan (batas 5/hari). Akun baru yang memenuhi syarat otomatis mendapat akses Plus 14 hari tanpa kartu kredit.';

  @override
  String get landingTierPlusTitle => 'Slera Plus';

  @override
  String get landingTierPlusBody => '2 akun · 1 dapur bersama · 120 Sparks gabungan/bulan (batas 25/hari) · cache resep offline tanpa batas · bebas iklan.';

  @override
  String get landingTierProTitle => 'Slera Pro';

  @override
  String get landingTierProBody => '6 akun · 2 dapur bersama · 300 Sparks gabungan/bulan (batas 50/hari) · koordinasi banyak juru masak · bebas iklan.';

  @override
  String get landingTrustKicker => 'Kepercayaan & Portabilitas';

  @override
  String get landingTrustTitle => 'Kamu meninjau setiap perubahan sebelum masuk ke dapurmu.';

  @override
  String get landingTrustPoint1 => 'AI dan OCR struk selalu menampilkan tingkat keyakinan dan meminta persetujuan sebelum mengubah stok dapur.';

  @override
  String get landingTrustPoint2 => 'Peringatan alergi, pantangan, dan preferensi diet tampil jelas tanpa memakai Sparks.';

  @override
  String get landingTrustPoint3 => 'Data dapur, daftar belanja, dan kalender rumah tangga tetap privat—profil publik tidak pernah memajang email pribadi.';

  @override
  String get landingTrustPoint4 => 'Cadangkan dan ekspor seluruh perpustakaan resepmu ke JSON atau Markdown dalam satu ketukan.';

  @override
  String get landingClosingKicker => 'Dibuat untuk dapurmu';

  @override
  String get landingClosingTitle => 'Resep, stok dapur, dan meja makan—dalam satu tempat.';

  @override
  String get landingClosingBody => 'Mulai gratis dengan 15 Sparks bulanan dan uji coba Plus 14 hari—tanpa kartu kredit, dan cadangan JSON atau Markdown kapan saja.';

  @override
  String get landingClosingCta => 'Buat akun gratis';

  @override
  String get landingFaqKicker => 'Pertanyaan umum';

  @override
  String get landingFaqTitle => 'Hal yang sering ditanyakan.';

  @override
  String get landingFaq1Q => 'Bisakah mencoba Slera sebelum membuat akun?';

  @override
  String get landingFaq1A => 'Bisa. Pilih Jelajahi sebagai Tamu untuk melihat resep, mengecek rincian bahan, dan langsung mencoba Mode Masak tanpa mendaftar.';

  @override
  String get landingFaq2Q => 'Apa yang terjadi setelah uji coba Plus 14 hari berakhir?';

  @override
  String get landingFaq2A => 'Tidak ada tagihan otomatis karena tidak memakai kartu kredit. Akun kembali ke paket Gratis sambil tetap menyimpan semua resep, daftar dapur, daftar belanja, Mode Masak, dan 15 Sparks bulanan.';

  @override
  String get landingFaq3Q => 'Mengapa ada impor 0 Sparks dan ada yang 1–2 Sparks?';

  @override
  String get landingFaq3A => 'Situs dengan data Schema.org, file Paprika, terjemahan, dan ekspor diproses langsung tanpa memanggil AI generatif sehingga selalu 0 Sparks. Sparks hanya dipakai untuk penguraian AI tak terstruktur, OCR struk, dan video.';

  @override
  String get landingFaq4Q => 'Bagaimana cara kerja dapur bersama rumah tangga?';

  @override
  String get landingFaq4A => 'Paket Plus (hingga 2 akun) dan Pro (hingga 6 akun) berbagi stok dapur, daftar belanja, kalender masak, chat berbagi resep, dan kuota Sparks gabungan secara langsung.';

  @override
  String get authReqMinLength => 'Minimal 8 karakter';

  @override
  String get authReqUppercase => 'Huruf besar (A-Z)';

  @override
  String get authReqNumber => 'Angka (0-9)';

  @override
  String get authReqSymbol => 'Simbol / khusus (@#\$...)';

  @override
  String get authPasswordsMatch => 'Kata sandi cocok';

  @override
  String get authPasswordsMismatch => 'Kata sandi tidak cocok';

  @override
  String get authTermsAndWord => ' dan ';

  @override
  String get expiryExpired => 'Kedaluwarsa';

  @override
  String get expiryToday => 'Kedaluwarsa Hari Ini';

  @override
  String get expiryTomorrow => 'Kedaluwarsa Besok';

  @override
  String expiryInDays(int days) {
    return 'Kedaluwarsa $days hari lagi';
  }

  @override
  String get priceFree => 'Gratis';

  @override
  String get perServingShort => 'porsi';

  @override
  String get guestBannerShort => 'Tamu · 1 pratinjau AI';

  @override
  String get guestBannerFull => 'Sesi Tamu · 1 pratinjau AI gratis';

  @override
  String get guestSaveProgressCta => 'Simpan / Daftar';

  @override
  String get guestUpgradeTitleBanner => 'Simpan progresmu';

  @override
  String get guestUpgradeTitleLimit => 'Pratinjau AI tamu sudah dipakai';

  @override
  String get guestUpgradeTitleDisabled => 'Buat akun gratis';

  @override
  String get guestUpgradeTitleConflict => 'Akun sudah terdaftar';

  @override
  String get guestUpgradeBodyBanner => 'Daftar gratis dengan Google atau Email untuk menyimpan resep dan isi dapurmu secara permanen.';

  @override
  String get guestUpgradeBodyLimit => 'Kamu sudah memakai 1 pratinjau AI gratis untuk tamu. Daftar gratis agar semua resep dan data dapurmu tetap tersimpan tanpa hilang.';

  @override
  String get guestUpgradeBodyDisabled => 'Pratinjau AI tamu sedang tidak tersedia. Buat akun gratis untuk melanjutkan.';

  @override
  String get guestUpgradeBodyConflict => 'Akun ini sudah ada di Slera. Pilih apakah kamu ingin menggabungkan resep dan data tamu ke akun tersebut, masuk tanpa menggabungkan, atau memakai email lain.';

  @override
  String get guestUpgradeContinueGoogle => 'Lanjutkan dengan Google';

  @override
  String get guestUpgradePasswordHint => 'Minimal 8 karakter';

  @override
  String get guestUpgradeSubmitCreate => 'Daftar & simpan data';

  @override
  String get guestUpgradeSubmitSignin => 'Masuk & gabungkan data tamu';

  @override
  String get guestConflictMerge => 'Masuk & gabungkan data tamu';

  @override
  String get guestConflictSwitch => 'Masuk tanpa menggabungkan';

  @override
  String get guestConflictCancel => 'Gunakan email lain / Batal';

  @override
  String get guestAccountCardTitle => 'Sesi Tamu Aktif';

  @override
  String get guestAccountCardBody => 'Tautkan Google atau Email & Kata sandi untuk menyimpan resep, stok dapur, dan daftar belanjamu secara permanen.';

  @override
  String get guestLogoutWarning => 'Keluar dari sesi tamu yang belum ditautkan akan menghapus akses ke data di perangkat ini. Lanjutkan?';

  @override
  String get guestNotNow => 'Nanti saja';

  @override
  String get guestInvalidEmail => 'Masukkan alamat email yang valid.';

  @override
  String get guestWeakPassword => 'Gunakan kata sandi minimal 8 karakter.';

  @override
  String get imageContextCopyImage => 'Salin gambar';

  @override
  String get imageContextCopyLink => 'Salin tautan gambar';

  @override
  String get imageContextOpenTab => 'Buka gambar di tab baru';

  @override
  String get imageCopiedSuccess => 'Gambar disalin';

  @override
  String get imageLinkCopiedSuccess => 'Tautan gambar disalin';

  @override
  String get slugNotFoundTitle => 'Halaman tidak ditemukan';

  @override
  String get slugNotFoundSubtitle => 'Pengguna atau resep tersebut tidak ditemukan.';

  @override
  String get backToHome => 'Kembali ke Beranda';

  @override
  String get guestMergeOnSignInLabel => 'Gabungkan data sesi tamu ke akun ini';

  @override
  String get navigationMenu => 'Menu navigasi';

  @override
  String get continueAsGuest => 'Lanjutkan sebagai Tamu';
}
