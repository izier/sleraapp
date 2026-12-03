import 'dart:ui';

/// Comprehensive bilingual legal documents for Slera (Privacy Policy & Terms of Service).
class LegalDocuments {
  LegalDocuments._();

  static String getPrivacyPolicy(Locale locale) {
    return locale.languageCode == 'id' ? privacyPolicyId : privacyPolicyEn;
  }

  static String getTermsOfService(Locale locale) {
    return locale.languageCode == 'id' ? termsOfServiceId : termsOfServiceEn;
  }

  static String getPrivacyPolicyTitle(Locale locale) {
    return locale.languageCode == 'id' ? 'Kebijakan Privasi' : 'Privacy Policy';
  }

  static String getTermsOfServiceTitle(Locale locale) {
    return locale.languageCode == 'id' ? 'Ketentuan Layanan' : 'Terms of Service';
  }

  // ==========================================
  // PRIVACY POLICY - ENGLISH
  // ==========================================
  static const String privacyPolicyEn = '''# Privacy Policy for Slera

**Effective date:** May 19, 2026  
**App name:** Slera  
**Developer:** Faiz Irfanudin  
**Contact email:** support@slera.app  

Slera is a recipe, cooking, and kitchen management application. This Privacy Policy explains how Slera collects, uses, stores, shares, and protects user information when users access or use the Slera mobile application, website, and related services.

By using Slera, you agree to the collection and use of information in accordance with this Privacy Policy.

---

## 1. Information We Collect

Slera may collect the following types of information depending on the features you use:

### 1.1 Account Information
When you create an account or sign in to Slera, we may collect:
- Name and Display Name
- Email address
- Username
- Profile photo / Avatar URL
- Unique User ID
- Authentication provider information (such as Google Sign-In or Apple Sign-In)
- Account creation, login timestamps, and subscription tier status

### 1.2 Recipe and Cooking Data
When you use Slera, you may create, save, upload, import, or generate recipe-related data:
- Recipe titles, descriptions, and notes
- Ingredients, quantities, and units
- Cooking steps and timer information
- Preparation and cooking times
- Serving sizes and portion adjustments
- Recipe photos and videos
- Saved recipes, collections, and favorites
- Source links and original author attributions
- Dietary tags, origin regions, and hardware categories

If you use a feature that imports recipes from a link or video, Slera may process the content available from that source, such as captions, descriptions, audio transcriptions, or other publicly available recipe-related content.

### 1.3 Kitchen, Pantry, and Shopping Data
If you use kitchen management features, Slera may collect and store:
- Pantry and inventory items
- Item names, quantities, and units
- Expiration dates and storage locations
- Shopping list items, checked statuses, and estimated prices
- Item photos and barcode data
- Household memberships and kitchen sharing configurations

### 1.4 User-Generated Content & Community
Slera may allow you to create or share content, such as:
- Published recipes and culinary variations
- Comments, ratings, and reviews
- Cooking plan entries and activity logs
- Household shared chat messages and interactions

### 1.5 Device and Technical Information
Slera may automatically collect technical diagnostics:
- Device type, model, and operating system
- App version and language/locale preferences
- Crash logs, error diagnostics, and performance metrics
- Security and App Check abuse prevention signals

### 1.6 AI Processing Data
Slera utilizes artificial intelligence features to help extract, format, summarize, translate, estimate prices, or generate recipe-related recommendations. Content you provide (recipe text, links, receipt photos, or dietary preferences) is processed by authorized AI providers (such as Google Gemini) to generate the requested output. Slera aims to process data through AI strictly to provide the immediate feature requested.

---

## 2. How We Use Your Information

Slera uses collected information to:
- Create, authenticate, and manage user accounts
- Provide recipe, cooking, pantry, and shopping list features
- Synchronize your culinary data seamlessly across your devices
- Process AI-powered recipe imports, OCR receipt parsing, price estimates, and translations
- Enable household collaboration and recipe sharing
- Deliver proactive reminders for pantry item expirations and cooking schedules
- Prevent fraud, spam, security breaches, and unauthorized access
- Provide customer support and address technical issues
- Comply with legal obligations and enforce our Terms of Service

---

## 3. Third-Party Services & Integrations

Slera integrates trusted third-party service providers:
- **Firebase / Google Cloud**: Authentication, Cloud Firestore database, Cloud Storage, App Check, and Crashlytics. (https://firebase.google.com/support/privacy)
- **Google Sign-In & Apple Sign-In**: Secure third-party authentication.
- **Google Gemini AI**: Multimodal recipe parsing, OCR, and smart suggestions.
- **Google Mobile Ads (AdMob)**: Serving optional ads for Free-tier users when enabled in production releases.
- **In-App Billing (Google Play / Apple App Store) & RevenueCat**: Processing and verifying subscription and Slera Sparks purchases. Full card details are processed directly by app store platforms and are never stored on Slera servers.

---

## 4. Data Sharing & Privacy Safeguards

**Slera does not sell your personal information.**  
We only share information:
- With infrastructure service providers necessary to operate the application.
- With members of your private Household group, according to your in-app sharing settings.
- When you explicitly choose to publish a recipe or profile publicly.
- When required by applicable law, regulation, or legal process.

---

## 5. Security & Data Retention

We implement robust security standards, including encrypted data transfers (HTTPS/TLS), fine-grained Firestore database access security rules, App Check attestation, and strict authentication controls.

Your data is retained for as long as your account remains active. When you delete your account, your personal information, private recipes, pantry inventory, and credentials are permanently deleted or anonymized within **30 days** (with backups clearing within 90 days).

---

## 6. Account & Data Deletion

You have the absolute right to delete your account and all associated data at any time:
1. **In-App**: Navigate to **Settings > Account Settings > Delete Account**.
2. **Web / Email**: Send a request to **support@slera.app** with the subject **"Delete my Slera account"** from your registered email address.
3. **Web Portal**: Visit **https://slera.web.app/account-deletion**.

---

## 7. Contact Us

For any privacy-related inquiries, data access requests, or concerns, please reach out to:

**Slera Support**  
**Developer:** Faiz Irfanudin  
**Email:** support@slera.app  
''';

  // ==========================================
  // PRIVACY POLICY - INDONESIAN
  // ==========================================
  static const String privacyPolicyId = '''# Kebijakan Privasi Slera

**Tanggal Berlaku:** 19 Mei 2026  
**Nama Aplikasi:** Slera  
**Pengembang:** Faiz Irfanudin  
**Email Kontak:** support@slera.app  

Slera adalah aplikasi manajemen resep, memasak, dan dapur pintar. Kebijakan Privasi ini menjelaskan bagaimana Slera mengumpulkan, menggunakan, menyimpan, membagikan, dan melindungi informasi pengguna saat Anda mengakses atau menggunakan aplikasi seluler, situs web, dan layanan terkait Slera.

Dengan menggunakan Slera, Anda menyetujui pengumpulan dan penggunaan informasi sesuai dengan Kebijakan Privasi ini.

---

## 1. Informasi yang Kami Kumpulkan

Slera dapat mengumpulkan jenis informasi berikut tergantung pada fitur yang Anda gunakan:

### 1.1 Informasi Akun
Saat Anda membuat akun atau masuk ke Slera, kami dapat mengumpulkan:
- Nama dan Nama Tampilan (Display Name)
- Alamat email
- Nama pengguna (Username unik)
- Foto profil / URL Avatar
- ID Pengguna unik (UID)
- Informasi penyedia autentikasi (seperti Google Sign-In atau Apple Sign-In)
- Waktu pembuatan akun, riwayat masuk, dan status langganan

### 1.2 Data Resep dan Memasak
Saat Anda menggunakan Slera, Anda dapat membuat, menyimpan, mengunggah, mengimpor, atau menghasilkan data terkait resep:
- Judul resep, deskripsi, dan catatan memasak
- Bahan-bahan, takaran kuantitas, dan satuan unit
- Langkah memasak dan pengatur waktu (timer)
- Waktu persiapan dan waktu memasak
- Porsi saji dan penyesuaian porsi
- Foto dan video resep
- Resep tersimpan, koleksi, dan favorit
- Tautan sumber dan atribusi pembuat asli
- Tag diet, wilayah asal kuliner, dan kategori peralatan masak

Jika Anda menggunakan fitur impor resep dari tautan atau video, Slera dapat memproses konten dari sumber tersebut seperti teks takarir (caption), deskripsi, atau transkrip audio untuk mengekstrak resep.

### 1.3 Data Dapur, Pantri, dan Belanja
Jika Anda menggunakan fitur manajemen dapur, Slera dapat mengumpulkan dan menyimpan:
- Barang pantri dan inventaris bahan dapur
- Nama bahan, jumlah stok, dan satuan
- Tanggal kedaluwarsa dan lokasi penyimpanan
- Daftar belanja, status centang beli, dan perkiraan harga
- Foto bahan dan pemindaian struk belanja
- Keanggotaan grup rumah tangga (Household) dan konfigurasi dapur bersama

### 1.4 Konten Pengguna & Komunitas
Slera memungkinkan Anda untuk berinteraksi dan berbagi konten:
- Resep publik dan variasi masakan
- Komentar, penilaian (rating), dan ulasan resep
- Rencana jadwal memasak dan log aktivitas
- Pesan obrolan bersama dalam grup rumah tangga

### 1.5 Informasi Perangkat dan Teknis
Slera secara otomatis mengumpulkan data diagnostik teknis:
- Jenis perangkat, model, dan sistem operasi
- Versi aplikasi dan pengaturan bahasa/lokalisasi
- Log crash, diagnostik error, dan metrik performa
- Sinyal keamanan dan pencegahan penyalahgunaan App Check

### 1.6 Pemrosesan Kecerdasan Buatan (AI)
Slera menyediakan fitur AI untuk membantu mengekstrak resep, memindai struk belanja (OCR), memperkirakan harga bahan, menerjemahkan resep, dan memberikan saran masakan. Konten yang Anda kirimkan diproses melalui penyedia AI resmi (seperti Google Gemini) khusus untuk menghasilkan fitur yang Anda minta.

---

## 2. Cara Kami Menggunakan Informasi Anda

Slera menggunakan informasi yang dikumpulkan untuk:
- Membuat, mengautentikasi, dan mengelola akun pengguna
- Menyediakan fitur resep, memasak, pantri, dan belanja
- Menyinkronkan data kuliner Anda di berbagai perangkat secara real-time
- Menjalankan pemrosesan AI untuk impor resep, OCR struk, estimasi harga, dan terjemahan
- Memfasilitasi kolaborasi memasak dalam grup rumah tangga
- Mengirimkan pengingat kedaluwarsa bahan pantri dan jadwal memasak
- Mencegah penipuan, spam, peretasan, dan akses tidak sah
- Memberikan layanan bantuan pelanggan dan perbaikan kendala teknis
- Mematuhi kewajiban hukum dan menegakkan Ketentuan Layanan kami

---

## 3. Layanan Pihak Ketiga

Slera bekerja sama dengan penyedia layanan pihak ketiga yang terpercaya:
- **Firebase / Google Cloud**: Autentikasi, basis data Cloud Firestore, Cloud Storage, App Check, dan Crashlytics. (https://firebase.google.com/support/privacy)
- **Google Sign-In & Apple Sign-In**: Layanan masuk pihak ketiga yang aman.
- **Google Gemini AI**: Pemrosesan multimodal resep, OCR struk, dan saran kuliner.
- **Google Mobile Ads (AdMob)**: Penayangan iklan opsional untuk pengguna paket Gratis saat diaktifkan pada rilis produksi.
- **In-App Billing (Google Play / Apple App Store) & RevenueCat**: Pemrosesan dan verifikasi transaksi langganan serta paket Slera Sparks. Detail kartu pembayaran diproses langsung oleh platform toko aplikasi dan tidak pernah disimpan di server Slera.

---

## 4. Berbagi Informasi & Perlindungan Data

**Slera tidak menjual data pribadi Anda kepada pihak mana pun.**  
Kami hanya membagikan data:
- Kepada penyedia infrastruktur yang diperlukan untuk operasional aplikasi.
- Kepada anggota grup Rumah Tangga (Household) Anda sesuai pengaturan privasi Anda.
- Saat Anda secara sukarela memublikasikan resep atau profil ke publik.
- Jika diwajibkan oleh hukum, pengadilan, atau peraturan perundang-undangan.

---

## 5. Keamanan & Retensi Data

Kami menerapkan standar keamanan tinggi termasuk enkripsi data (HTTPS/TLS), aturan keamanan database Firestore berbasis izin otentikasi, App Check, dan pemantauan sistem.

Data Anda disimpan selama akun Anda aktif. Saat akun dihapus, data pribadi, resep privat, inventaris pantri, dan kredensial Anda akan dihapus secara permanen atau dianonimkan dalam waktu **30 hari** (dengan cadangan backup terhapus penuh dalam 90 hari).

---

## 6. Penghapusan Akun & Data

Anda berhak menghapus akun dan seluruh data terkait kapan saja:
1. **Di Dalam Aplikasi**: Buka menu **Pengaturan > Pengaturan Akun > Hapus Akun**.
2. **Melalui Email**: Kirim email ke **support@slera.app** dengan subjek **"Delete my Slera account"** dari email yang terdaftar.
3. **Portal Web**: Kunjungi **https://slera.web.app/account-deletion**.

---

## 7. Hubungi Kami

Jika Anda memiliki pertanyaan, keluhan, atau permintaan terkait Kebijakan Privasi ini, silakan hubungi:

**Slera Support**  
**Pengembang:** Faiz Irfanudin  
**Email:** support@slera.app  
''';

  // ==========================================
  // TERMS OF SERVICE - ENGLISH
  // ==========================================
  static const String termsOfServiceEn = '''# Terms of Service for Slera

**Effective date:** May 19, 2026  
**App name:** Slera  
**Developer:** Faiz Irfanudin  
**Contact email:** support@slera.app  

Welcome to Slera. These Terms of Service ("Terms") govern your access to and use of the Slera mobile application, website, content, and kitchen management services (collectively, the "Service").

By creating an account, accessing, or using Slera, you agree to be bound by these Terms. If you do not agree to these Terms, please do not use the Service.

---

## 1. Eligibility & Account Registration

- You must be at least 13 years of age (or the minimum legal age in your country) to create an account and use Slera.
- When creating an account, you must provide accurate, current, and complete information.
- You are responsible for maintaining the confidentiality of your account credentials and for all activities that occur under your account.
- You agree to notify us immediately at **support@slera.app** of any unauthorized use or security breach of your account.

---

## 2. Use of Services & Acceptable Conduct

Slera grants you a personal, non-exclusive, non-transferable, revocable license to use the Service for personal, non-commercial culinary management.

You agree **NOT** to:
- Use the Service for any unlawful, fraudulent, harmful, or abusive purpose.
- Upload, post, or distribute content that is defamatory, obscene, harassing, hateful, or infringes on third-party intellectual property or privacy rights.
- Attempt to reverse engineer, decompile, scrape, overload, or disrupt Slera servers, APIs, or infrastructure.
- Circumvent or attempt to bypass App Check security, authentication tokens, rate limits, or paywalls.
- Create multiple accounts to abuse free Slera Sparks, promotions, or referral systems.

---

## 3. User Content & Intellectual Property

### 3.1 Your Content
You retain all copyright and ownership rights to the original recipe text, images, notes, and content that you create and upload to Slera ("User Content").

### 3.2 License to Slera
By submitting, posting, or sharing User Content on or through the Service, you grant Slera a worldwide, non-exclusive, royalty-free license to host, store, display, format, reproduce, and adapt your content solely for the purpose of operating, maintaining, providing, and improving the Service (and displaying it to other users if you choose public visibility).

### 3.3 Slera Intellectual Property
All rights, title, and interest in and to the Slera application, logo, design system, UI/UX components, code, algorithms, and documentation are the exclusive intellectual property of Slera and its developer.

---

## 4. AI-Generated Features & Cooking Disclaimers

### 4.1 AI-Assisted Output
Slera incorporates AI models (such as Google Gemini) for automated recipe importing, text extraction, receipt OCR parsing, ingredient substitutions, price estimations, and culinary advice. While we strive for high accuracy, AI outputs may occasionally contain errors, hallucinations, or incomplete instructions.

### 4.2 Culinary, Health, and Allergen Disclaimer
**SLERA IS A COOKING COMPANION AND NOT A SUBSTITUTE FOR PROFESSIONAL MEDICAL, NUTRITIONAL, OR FOOD SAFETY ADVICE.**
- You are solely responsible for inspecting ingredients, verifying allergen labels, ensuring proper food storage temperatures, checking expiration dates, and observing safe cooking practices (e.g. meat internal temperatures).
- Slera does not warrant or guarantee that recipes, ingredient substitution suggestions, or allergen warnings are 100% error-free or free from cross-contamination risks.
- Slera shall not be held liable for foodborne illness, allergic reactions, burns, injuries, or property damage arising from cooking activities.

### 4.3 Market Prices Disclaimer
Estimated ingredient and recipe prices shown in Slera are approximations based on historical or regional averages and may differ from actual retail store prices.

---

## 5. Subscriptions, In-App Purchases, and Billing

### 5.1 Free and Paid Tiers
Slera offers free access with standard limits, as well as optional paid subscription plans (such as Slera Plus and Slera Pro) that provide more monthly Slera Sparks, expanded household accounts, and an ad-free experience.

### 5.2 Store Billing
Purchases and subscriptions are processed directly through the **Apple App Store** or **Google Play Store**. Subscription fees are billed in advance on a recurring monthly or annual basis depending on your selection.

### 5.3 Cancellation and Refunds
You can cancel your subscription at any time through your Google Play or Apple ID subscription management settings. Cancellation takes effect at the end of the current billing cycle. Refunds are governed by the respective policies of the Apple App Store and Google Play Store.

---

## 6. Termination & Account Deletion

- You may terminate your account at any time via the in-app settings or by contacting **support@slera.app**.
- Slera reserves the right to suspend or terminate your access to the Service immediately, without prior notice or liability, if you violate these Terms or engage in fraudulent or harmful conduct.

---

## 7. Disclaimer of Warranties

THE SERVICE IS PROVIDED ON AN "AS IS" AND "AS AVAILABLE" BASIS, WITHOUT WARRANTIES OF ANY KIND, EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT.

---

## 8. Limitation of Liability

TO THE MAXIMUM EXTENT PERMITTED BY APPLICABLE LAW, IN NO EVENT SHALL SLERA, ITS DEVELOPER, OR ITS AFFILIATES BE LIABLE FOR ANY INDIRECT, INCIDENTAL, SPECIAL, CONSEQUENTIAL, OR PUNITIVE DAMAGES, OR ANY LOSS OF PROFITS, DATA, USE, OR GOODWILL, ARISING OUT OF OR IN CONNECTION WITH YOUR USE OF THE SERVICE.

---

## 9. Changes to Terms

We may update or modify these Terms from time to time. When changes occur, the updated date at the top will be revised. Continued use of Slera after changes take effect constitutes your agreement to the new Terms.

---

## 10. Contact Us

If you have any questions or concerns regarding these Terms of Service, please contact:

**Slera Support**  
**Developer:** Faiz Irfanudin  
**Email:** support@slera.app  
''';

  // ==========================================
  // TERMS OF SERVICE - INDONESIAN
  // ==========================================
  static const String termsOfServiceId = '''# Ketentuan Layanan Slera

**Tanggal Berlaku:** 19 Mei 2026  
**Nama Aplikasi:** Slera  
**Pengembang:** Faiz Irfanudin  
**Email Kontak:** support@slera.app  

Selamat datang di Slera. Ketentuan Layanan ini ("Ketentuan") mengatur akses dan penggunaan Anda atas aplikasi seluler, situs web, konten, dan layanan manajemen dapur Slera (secara kolektif disebut "Layanan").

Dengan membuat akun, mengakses, atau menggunakan Slera, Anda setuju untuk terikat oleh Ketentuan ini. Jika Anda tidak menyetujui Ketentuan ini, mohon untuk tidak menggunakan Layanan.

---

## 1. Kelayakan & Pendaftaran Akun

- Anda harus berusia minimal 13 tahun (atau usia legal minimum di negara Anda) untuk membuat akun dan menggunakan Slera.
- Saat mendaftar akun, Anda wajib memberikan informasi yang akurat, terkini, dan lengkap.
- Anda bertanggung jawab penuh untuk menjaga kerahasiaan kata sandi akun Anda dan seluruh aktivitas yang terjadi di bawah akun Anda.
- Anda wajib segera memberi tahu kami di **support@slera.app** jika menemukan penggunaan akun tanpa izin atau pelanggaran keamanan.

---

## 2. Penggunaan Layanan & Etika Pengguna

Slera memberi Anda lisensi pribadi, non-eksklusif, tidak dapat dipindahtangankan, dan dapat dibatalkan untuk menggunakan Layanan untuk keperluan manajemen kuliner pribadi non-komersial.

Anda setuju untuk **TIDAK**:
- Menggunakan Layanan untuk tujuan ilegal, penipuan, merugikan, atau melanggar hukum.
- Mengunggah, mengirimkan, atau menyebarkan konten yang memfitnah, cabul, melecehkan, mengandung kebencian, atau melanggar hak cipta / privasi pihak lain.
- Mencoba membongkar kode sumber (reverse engineer), decompile, melakukan scraping massal, atau membebani infrastruktur server Slera.
- Melewati atau meretas sistem keamanan App Check, token autentikasi, batas kuota, atau sistem pembayaran.
- Membuat akun ganda secara massal untuk menyalahgunakan kuota Slera Sparks gratis atau promosi.

---

## 3. Hak Kekayaan Intelektual & Konten Pengguna

### 3.1 Konten Milik Anda
Hak cipta dan kepemilikan atas teks resep asli, foto, catatan, dan konten yang Anda buat dan unggah ke Slera ("Konten Pengguna") tetap menjadi milik Anda sepenuhnya.

### 3.2 Lisensi untuk Slera
Dengan mengunggah atau membagikan Konten Pengguna di Slera, Anda memberi Slera lisensi bebas royalti, non-eksklusif di seluruh dunia untuk menyimpan, menampilkan, memformat, dan menyesuaikan konten tersebut semata-mata untuk tujuan operasional, pemeliharaan, dan peningkatan Layanan (serta menampilkannya kepada pengguna lain jika Anda memilih visibilitas publik).

### 3.3 Hak Cipta Slera
Seluruh hak atas aplikasi Slera, logo, desain visual, antarmuka pengguna (UI/UX), kode program, algoritma, dan dokumentasi adalah kekayaan intelektual eksklusif Slera dan pengembangnya.

---

## 4. Fitur AI & Penafian (Disclaimer) Memasak

### 4.1 Hasil Kecerdasan Buatan (AI)
Slera menyertakan model AI (seperti Google Gemini) untuk impor resep otomatis, pemindaian OCR struk belanja, substitusi bahan, estimasi harga, dan saran memasak. Meskipun kami mengupayakan akurasi terbaik, hasil AI dapat sesekali memiliki ketidaktepatan atau instruksi yang perlu disesuaikan.

### 4.2 Penafian Kesehatan, Alergi, dan Keselamatan Memasak
**SLERA ADALAH PENDAMPING MEMASAK DAN BUKAN PENGGANTI SARAN MEDIS, GIZI, ATAU KESELAMATAN PANGAN PROFESIONAL.**
- Anda bertanggung jawab penuh untuk memeriksa kondisi bahan makanan, memverifikasi label alergen, memastikan suhu penyimpanan yang tepat, memeriksa tanggal kedaluwarsa, dan menerapkan teknik memasak yang aman (misalnya tingkat kematangan daging).
- Slera tidak menjamin bahwa rekomendasi resep, penggantian bahan, atau peringatan alergen 100% bebas dari risiko atau kontaminasi silang.
- Slera tidak bertanggung jawab atas keracunan makanan, reaksi alergi, luka bakar, cedera, atau kerusakan materi akibat aktivitas memasak pengguna.

### 4.3 Penafian Harga Pasar
Estimasi harga bahan dan perkiraan biaya resep yang ditampilkan di Slera adalah estimasi rata-rata pasar dan dapat berbeda dari harga toko fisik di lokasi Anda.

---

## 5. Langganan, Pembelian In-App, dan Pembayaran

### 5.1 Paket Gratis dan Berlangganan
Slera menyediakan akses gratis dengan batasan standar, serta opsi langganan berbayar (seperti Slera Plus dan Slera Pro) yang memberikan kuota Slera Sparks lebih besar, kapasitas akun keluarga lebih banyak, dan pengalaman bebas iklan.

### 5.2 Penagihan Toko Aplikasi
Pembelian dan perpanjangan langganan diproses langsung melalui **Google Play Store** atau **Apple App Store**. Biaya langganan ditagihkan di muka secara berulang (bulanan atau tahunan) sesuai pilihan Anda.

### 5.3 Pembatalan dan Pengembalian Dana
Anda dapat membatalkan langganan kapan saja melalui pengaturan langganan di Google Play atau Apple ID Anda. Pembatalan berlaku pada akhir periode tagihan aktif. Kebijakan pengembalian dana mengikuti ketentuan resmi Google Play Store dan Apple App Store.

---

## 6. Penghentian & Penghapusan Akun

- Anda dapat menghapus akun Anda kapan saja melalui menu pengaturan aplikasi atau mengirim email ke **support@slera.app**.
- Slera berhak menangguhkan atau menghentikan akses Anda ke Layanan jika Anda terbukti melanggar Ketentuan ini atau melakukan tindakan berbahaya/penipuan.

---

## 7. Batasan Tanggung Jawab

LAYANAN INI DISEDIAKAN "SEBAGAIMANA ADANYA" TANPA JAMINAN APAPUN BAIK TERSURAT MAUPUN TERSIRAT. SEJAUH DIIZINKAN OLEH HUKUM YANG BERLAKU, SLERA DAN PENGEMBANGNYA TIDAK BERTANGGUNG JAWAB ATAS KERUGIAN TIDAK LANGSUNG, INSIDENTAL, ATAU KONSEKUENSIAL YANG TIMBUL DARI PENGGUNAAN LAYANAN INI.

---

## 8. Perubahan Ketentuan

Kami dapat memperbarui Ketentuan Layanan ini sewaktu-waktu. Tanggal pembaruan akan tertera di bagian atas dokumen ini. Dengan terus menggunakan Slera setelah perubahan berlaku, Anda menyetujui Ketentuan yang diperbarui tersebut.

---

## 9. Hubungi Kami

Jika Anda memiliki pertanyaan mengenai Ketentuan Layanan ini, silakan hubungi:

**Slera Support**  
**Pengembang:** Faiz Irfanudin  
**Email:** support@slera.app  
''';
}
