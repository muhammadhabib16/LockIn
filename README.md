# LockIn — Personal Productivity & App Blocker (Hybrid Flutter + Kotlin)

**LockIn** adalah aplikasi produktivitas *all-in-one* dan *app blocker* personal berbasis Android dengan arsitektur **Hybrid (Flutter untuk UI & manajemen data + Kotlin Native untuk *background service* & *overlay*)**.

Dirancang dengan prinsip **Offline-First**, **Lightweight Background**, **Banking-App Safe** (menggunakan `UsageStatsManager` tanpa `AccessibilityService`), serta mendukung tema adaptif **Light / Dark / System** dengan dua gaya visual: **Soft Casual** (bawaan) dan **Soft Cartoon / Anime**.

---

## Fitur Utama (v1)

1. **App Blocker & Custom Media Overlay (Banking-App Safe)**
   * Memantau aplikasi target (Instagram, TikTok, X, YouTube, dll.) menggunakan **`UsageStatsManager` + *Foreground Service*** (`FOREGROUND_SERVICE_SPECIAL_USE`) **tanpa `AccessibilityService`**, sehingga 100% aman dan tidak bentrok dengan aplikasi perbankan (*Livin', BRImo, myBCA, BCA mobile, DANA*, dll.).
   * Otomatis menghentikan *polling* (**0% CPU**) saat layar dimatikan (`ACTION_SCREEN_OFF`).
   * **Batas Waktu & Cooldown:** Mendukung mode **Per Sesi** maupun **Akumulasi Harian** (`DAILY_TOTAL`) serta *cooldown* persisten berbasis *timestamp*.
   * **Custom Pop-up Adaptif:** Mendukung teks kostum, **Gambar / GIF animasi (Coil)**, dan **Video *looping* (Media3 ExoPlayer `TextureView`)** yang tingginya otomatis menyesuaikan rasio asli media, dilengkapi tombol *Mute/Unmute*, *Pinned Priority Tasks*, **auto-pause** otomatis untuk TikTok FYP / IG Reels / YouTube Shorts (`AUDIOFOCUS_GAIN` + *minimize* ke Home), serta tombol **"Kembali ke Home"** & **"Buka LockIn"**.
   * **Jadwal Fokus Rutin (*Focus Schedules*):** Blokir otomatis berbasis jam & hari (termasuk jadwal lintas tengah malam seperti *Wind Down* `22:00–06:00`).

2. **Pomodoro Focus Timer Terintegrasi Blocker**
   * Durasi fleksibel yang dapat dikustomisasi penuh (*Focus* `1–180` mnt, *Short Break* `1–60` mnt, *Long Break* `1–90` mnt) plus *Quick Presets* (*Classic 25/5*, *Deep 50/10*, *Sprint 15/3*, *Ultra 90/15*) dan *Focus Tag* aktivitas.
   * Otomatis memblokir ketat aplikasi sosmed selama fase **Fokus** berjalan (`pomodoro_focus_until`).
   * Akurat berbasis *end-timestamp* meski aplikasi ditutup, lengkap dengan notifikasi lokal dan penjadwalan ulang otomatis pasca-*restart* HP lewat `BootReceiver.kt`.

3. **Productivity Streak & Dashboard**
   * Menghitung **Current Streak**, **Longest Streak**, menit fokus harian, dan indikator **7 hari terakhir** berbasis tanggal lokal (`YYYY-MM-DD`).
   * Otomatis ter-update setiap kali sesi Pomodoro atau tugas di *Notes* diselesaikan.

4. **Categorized Notes & Checklist (`sqflite`)**
   * Manajemen catatan dan tugas terkelompok berdasarkan kategori dengan warna aksen pastel, pencarian instan, *swipe-to-delete*, serta fitur **Pin to Blocker Pop-up** (otomatis disinkronkan ke `SharedPreferences` untuk ditampilkan di *overlay* native).

5. **Google Calendar & Daily Rhythm Timeline**
   * Integrasi native langsung ke Android `CalendarContract` (`CalendarHelper.kt`, nol dependensi plugin eksternal) dengan prioritas otomatis pada akun Google/Gmail.
   * *Weekly Date Strip* 7 hari dan *Hourly Vertical Timeline* yang menggabungkan agenda Google Calendar (*Sky Blue*) dengan *Focus Schedules* (*Mint dashed border*), plus form tambah agenda baru yang langsung tersinkron ke Google Calendar.

6. **Adaptive Theme & Style Pack**
   * Pilihan kecerahan (**Light**, **Dark**, **System**), 4 **Accent Swatches** (*Mint, Periwinkle, Warm Peach, Sakura Pink*), serta *Theme Pack* **Soft Casual** vs **Anime / Cartoon** (*2px ink outline*, *comic offset shadow*, dan maskot chibi) yang tersinkron hingga ke *pop-up overlay* Kotlin.

---

## Arsitektur Sistem

```text
+-----------------------------------------------------------------------+
|              FLUTTER LAYER (DART - UI & RIVERPOD STATE)               |
|  [Splash & Onboarding] [Dashboard] [Pomodoro] [Notes] [Blocker]       |
|  [Calendar Timeline] [Theme Picker] [Quick Setup Permissions]         |
+------------------------+------------------------+---------------------+
                         |                        |
         (MethodChannel) | (SharedPreferences)    | (Internal Storage)
                         v                        v
+-----------------------------------------------------------------------+
|                   ANDROID NATIVE LAYER (KOTLIN)                       |
|  [MainActivity.kt]          --> MethodChannel Blocker & Calendar      |
|  [AppBlockerService.kt]     --> Foreground Service + UsageStatsManager|
|  [OverlayManager.kt]        --> WindowManager + Coil + Media3 Video   |
|  [ScheduleEvaluator.kt]     --> Evaluasi jadwal, cooldown, Pomodoro   |
|  [CalendarHelper.kt]        --> Baca/tulis Android CalendarContract   |
|  [BootReceiver.kt]          --> Auto-start FGS & jadwal ulang alarm   |
|  [PomodoroAlarmReceiver.kt] --> Notifikasi akhir sesi pasca-restart   |
+-----------------------------------------------------------------------+
```

---

## Tech Stack

| Lapisan | Teknologi / Package |
| :--- | :--- |
| **UI & State** | Flutter (Dart `^3.13.1`), `flutter_riverpod` (`^3.5.0`) |
| **Database Lokal** | `sqflite`, `path` |
| **Shared State (Dart ↔ Kotlin)** | `shared_preferences` (`FlutterSharedPreferences` + format JSON) |
| **Notifikasi & Alarm** | `flutter_local_notifications`, `timezone`, Android `AlarmManager` |
| **Media & Storage** | `image_picker`, `path_provider`, **Coil** (`2.7.0` + `coil-gif`), **AndroidX Media3 ExoPlayer** (`1.5.1`) |
| **Deteksi App & Kalender** | Android `UsageStatsManager`, `WindowManager`, `AudioManager`, `CalendarContract` (Kotlin Native) |

---

## Struktur Folder Utama

```text
lockinapp/
├── assets/images/                        # Ilustrasi onboarding & maskot chibi (offline)
├── docs/
│   ├── blueprint-aplikasi-produktivitas-hybrid.md
│   ├── desain-ui-ux-aplikasi-produktivitas-lengkap.md
│   └── UI Aplikasi/                      # Referensi desain HTML tiap layar
├── android/app/src/main/
│   ├── AndroidManifest.xml
│   ├── res/
│   │   ├── drawable/                     # Adaptive Icon Vector & drawable overlay
│   │   ├── drawable-nodpi/               # Aset maskot chibi untuk overlay native
│   │   ├── layout/overlay_blocker.xml    # Layout pop-up pemblokir adaptif
│   │   └── mipmap-anydpi-v26/            # Konfigurasi Adaptive Launcher Icon
│   └── kotlin/com/example/lockinapp/
│       ├── MainActivity.kt
│       ├── AppBlockerService.kt
│       ├── OverlayManager.kt
│       ├── ScheduleEvaluator.kt
│       ├── CalendarHelper.kt
│       ├── BootReceiver.kt
│       └── PomodoroAlarmReceiver.kt
└── lib/
    ├── main.dart
    ├── core/
    │   ├── database/database_helper.dart
    │   ├── native/                       # blocker_bridge.dart, calendar_bridge.dart
    │   ├── services/                     # media_storage_helper.dart, notification_service.dart
    │   └── theme/app_theme.dart          # RhythmPalette & RhythmCard (Casual & Anime)
    ├── data/
    │   ├── models/                       # BlockerConfig, Note, Category, Schedule, FocusSession, DailyStat, CalendarEvent
    │   └── repositories/                 # notes_repository.dart, streak_repository.dart
    └── presentation/
        ├── providers/                    # theme, permission, blocker, pomodoro, streak, notes, calendar
        ├── screens/                      # splash, onboarding, permission_onboarding, main_shell, dashboard, pomodoro, notes, blocker_settings, calendar, theme_settings
        └── widgets/                      # circular_timer.dart, streak_badge.dart
```

---

## Izin Sistem Android yang Digunakan

1. **Display Over Other Apps (`SYSTEM_ALERT_WINDOW`)** — Menampilkan kartu *pop-up* pemblokir di atas aplikasi target.
2. **Usage Access (`PACKAGE_USAGE_STATS`)** — Mendeteksi aplikasi *foreground* tanpa `AccessibilityService` (aman untuk aplikasi perbankan).
3. **Exact Alarms & Notifications (`SCHEDULE_EXACT_ALARM`, `POST_NOTIFICATIONS`)** — Memastikan alarm akhir sesi Pomodoro berbunyi tepat waktu di Android 13+.
4. **Unrestricted Battery (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`)** — Menjaga *Foreground Service* tetap aktif 24/7 di perangkat dengan manajemen RAM agresif.
5. **Calendar (`READ_CALENDAR`, `WRITE_CALENDAR`)** — Membaca dan menambahkan agenda ke akun Google Calendar perangkat.

---

## Panduan Pengembangan & Build

### Prasyarat
* Flutter SDK (Dart `>=3.13.1`) & Android SDK (`compileSdk = 37`, `minSdk = 24`, JDK 17).
* *(Windows)* Aktifkan **Developer Mode** (`start ms-settings:developers`) agar *symlink* plugin Flutter berjalan lancar.

### Menjalankan di Perangkat Android (Debug)
```bash
flutter pub get
flutter run
```

### Static Analysis
```bash
dart analyze
```

### Build APK Release (Sideload Personal)
```bash
flutter build apk --release
```
Output APK tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

---

## Dokumentasi Proyek
* **Arsitektur & Spesifikasi Teknis:** [docs/blueprint-aplikasi-produktivitas-hybrid.md](docs/blueprint-aplikasi-produktivitas-hybrid.md)
* **Panduan Desain UI/UX:** [docs/desain-ui-ux-aplikasi-produktivitas-lengkap.md](docs/desain-ui-ux-aplikasi-produktivitas-lengkap.md)
