# Handover Specification: Laravel Notification + Firebase Cloud Messaging (FCM)
## Aplikasi Mobile Presensi Puskesmas Merdeka (Flutter ↔ Laravel 13)

**Versi Dokumen:** 1.0  
**Target Implementasi:** Backend Laravel 13 (`staging-pkm.punyasain.my.id` / Produksi)  
**Firebase Project:** `absensi-pkm-merdeka` (`Project Number: 165953762825`)  
**Android Package / App ID:** `com.punyasain.presensimerdeka` (`1:165953762825:android:d29b45ba93162803faaad8`)  
**Status Sisi Flutter:** Sudah diimplementasikan dan siap terintegrasi (`v1.0.0+3`).

---

## 1. Tujuan Integrasi

Memungkinkan server Laravel mengirim **push notification pengingat presensi** (masuk & keluar) serta **notifikasi perubahan status pengajuan absensi** ke aplikasi mobile Flutter melalui Firebase Cloud Messaging (FCM), sehingga pengguna cukup **mengetuk notifikasi** untuk langsung diarahkan ke layar terkait (`/presensi/masuk`, `/presensi/keluar`, atau `/pengajuan/{id}`).

---

## 2. Kontrak API yang Dibutuhkan dari Laravel

### 2.1 Simpan / Perbarui FCM Token Perangkat
Aplikasi Flutter otomatis memanggil endpoint ini setelah login/auto-login berhasil dan setiap kali FCM token diperbarui (`onTokenRefresh`).

- **Endpoint:** `POST /api/v1/auth/fcm-token`
- **Auth:** `Authorization: Bearer <sanctum_token>` (wajib di dalam middleware `auth:sanctum`)
- **Rate Limit:** `60 req/menit`
- **Request Body (JSON):**
  ```json
  {
    "fcm_token": "eXampleFcmTokenStringFromFirebaseDevice...",
    "platform": "android"
  }
  ```
- **Validasi:**
  - `fcm_token`: `required|string|max:500`
  - `platform`: `nullable|in:android,ios`
- **Response `200 OK`:**
  ```json
  {
    "message": "FCM token berhasil disimpan."
  }
  ```

### 2.2 Pembersihan Token saat Logout (Disarankan)
Pada endpoint yang sudah ada:
- `POST /api/v1/auth/logout`: hapus FCM token perangkat terkait (jika disimpan per token/device) atau kosongkan jika 1 token per user.
- `POST /api/v1/auth/logout-all`: hapus seluruh FCM token milik user tersebut agar tidak lagi menerima notifikasi.

---

## 3. Kontrak Payload FCM (Wajib Sesuai Routing Flutter)

Aplikasi Flutter sudah mendaftarkan channel notifikasi Android dan deep-link router dengan kontrak berikut:

### 3.1 Android Notification Channel
- **Channel ID:** `presensi_reminder_channel` *(wajib disertakan pada `android.notification.channel_id` agar muncul sebagai high-priority heads-up notification di Android 8–16)*

### 3.2 Broadcast Topic (Opsional untuk Pengingat Massal)
- Setiap perangkat Flutter otomatis subscribe ke topic **`presensi_all`**.
- Namun untuk pengingat yang dipersonalisasi (mis. *hanya pegawai yang belum presensi masuk/keluar hari ini*), gunakan pengiriman per user via `fcm_token`.

### 3.3 Payload `data` untuk Deep-Link Navigasi
Semua nilai di dalam objek `data` FCM **harus bertipe string**.

| Skenario Notifikasi | `data.type` | `data.route` | Field Tambahan | Layar Tujuan di Flutter |
| :--- | :--- | :--- | :--- | :--- |
| Pengingat Presensi Masuk | `presensi_masuk` | `/presensi/masuk` | - | Langsung buka form **Presensi Masuk** (GPS + Face Liveness Selfie) |
| Pengingat Presensi Keluar | `presensi_keluar` | `/presensi/keluar` | - | Langsung buka form **Presensi Keluar** (Kegiatan Harian + GPS + Selfie) |
| Status Pengajuan (Disetujui/Ditolak) | `pengajuan_status` | `/pengajuan/{id}` | `pengajuan_id`: `"{id}"` | Langsung buka **Detail Pengajuan `{id}`** |
| Pengingat Umum / Rekap | `riwayat` | `/riwayat` | - | Tab **Riwayat & Rekap** |
| Fallback (jika kosong/tidak dikenali) | - | `/presensi` | - | Tab **Beranda Presensi** |

**Contoh Payload FCM HTTP v1 yang Diharapkan:**
```json
{
  "message": {
    "token": "<user_fcm_token>",
    "notification": {
      "title": "Waktunya Presensi Masuk",
      "body": "Ketuk notifikasi ini untuk langsung melakukan presensi masuk."
    },
    "data": {
      "type": "presensi_masuk",
      "route": "/presensi/masuk"
    },
    "android": {
      "priority": "high",
      "notification": {
        "channel_id": "presensi_reminder_channel"
      }
    }
  }
}
```

---

## 4. Panduan Implementasi di Laravel 13

### 4.1 Instalasi Paket & Kredensial Firebase
```bash
composer require laravel-notification-channels/fcm kreait/laravel-firebase
```

1. Buka Firebase Console project **`absensi-pkm-merdeka`** → **Project Settings** → **Service Accounts** → **Generate new private key**.
2. Simpan file JSON tersebut di server (jangan commit ke Git!), mis. `storage/app/firebase/service-account.json`.
3. Tambahkan ke `.env`:
   ```env
   FIREBASE_CREDENTIALS=storage/app/firebase/service-account.json
   ```

### 4.2 Migrasi Database
**Opsi Ringan (1 token per user):** tambahkan kolom `fcm_token` (`string(500)->nullable()`) di tabel `users`.

**Opsi Multi-Perangkat (Direkomendasikan jika pegawai bisa login di >1 HP):**
```php
Schema::create('user_fcm_tokens', function (Blueprint $table) {
    $table->ulid('id')->primary();
    $table->foreignUlid('user_id')->constrained()->cascadeOnDelete();
    $table->string('token', 500)->unique();
    $table->string('platform', 20)->default('android');
    $table->timestamp('last_used_at')->nullable();
    $table->timestamps();
});
```

### 4.3 Method Routing di Model `User`
```php
// app/Models/User.php
public function fcmTokens()
{
    return $this->hasMany(UserFcmToken::class);
}

/**
 * Digunakan otomatis oleh laravel-notification-channels/fcm
 */
public function routeNotificationForFcm(): array
{
    return $this->fcmTokens()->pluck('token')->all();
}
```
*(Jika memakai kolom tunggal `users.fcm_token`, cukup return `?string`: `return $this->fcm_token;`)*

### 4.4 Controller Endpoint `POST /api/v1/auth/fcm-token`
```php
public function storeFcmToken(Request $request): JsonResponse
{
    $validated = $request->validate([
        'fcm_token' => ['required', 'string', 'max:500'],
        'platform'  => ['nullable', 'in:android,ios'],
    ]);

    UserFcmToken::updateOrCreate(
        ['token' => $validated['fcm_token']],
        [
            'user_id'      => $request->user()->id,
            'platform'     => $validated['platform'] ?? 'android',
            'last_used_at' => now(),
        ]
    );

    return response()->json([
        'message' => 'FCM token berhasil disimpan.',
    ]);
}
```

### 4.5 Kelas Notification (`PengingatPresensiNotification` & `StatusPengajuanNotification`)
```php
<?php

namespace App\Notifications;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Notifications\Notification;
use NotificationChannels\Fcm\FcmChannel;
use NotificationChannels\Fcm\FcmMessage;
use NotificationChannels\Fcm\Resources\AndroidConfig;
use NotificationChannels\Fcm\Resources\AndroidNotification;
use NotificationChannels\Fcm\Resources\Notification as FcmNotification;

class PengingatPresensiNotification extends Notification implements ShouldQueue
{
    use Queueable;

    public function __construct(
        public readonly string $tipe = 'presensi_masuk', // 'presensi_masuk' | 'presensi_keluar'
    ) {}

    public function via(object $notifiable): array
    {
        return [FcmChannel::class];
    }

    public function toFcm(object $notifiable): FcmMessage
    {
        $isMasuk = $this->tipe === 'presensi_masuk';

        return (new FcmMessage(
            notification: new FcmNotification(
                title: $isMasuk
                    ? 'Waktunya Presensi Masuk'
                    : 'Waktunya Presensi Pulang',
                body: $isMasuk
                    ? 'Ketuk notifikasi ini untuk langsung mengisi presensi masuk.'
                    : 'Jangan lupa isi kegiatan harian dan presensi keluar sekarang.',
            ),
        ))
        ->data([
            'type'  => $this->tipe,
            'route' => $isMasuk ? '/presensi/masuk' : '/presensi/keluar',
        ])
        ->android(
            AndroidConfig::create()
                ->setPriority('HIGH')
                ->setNotification(
                    AndroidNotification::create()
                        ->setChannelId('presensi_reminder_channel')
                )
        );
    }
}
```

Untuk notifikasi persetujuan/penolakan pengajuan:
```php
->data([
    'type'         => 'pengajuan_status',
    'pengajuan_id' => (string) $this->pengajuan->id,
    'route'        => '/pengajuan/' . $this->pengajuan->id,
])
```

### 4.6 Penjadwalan Pengingat (`routes/console.php`)
Sesuaikan dengan jadwal kerja & zona waktu **`Asia/Jakarta` (WIB)** serta pengecualian hari libur/cuti/izin/sakit:
```php
use App\Models\User;
use App\Notifications\PengingatPresensiNotification;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Schedule;

// Pengingat presensi masuk (mis. 15 menit sebelum jam masuk)
Schedule::call(function () {
    User::whereHas('fcmTokens')
        ->whereDoesntHave('absensiHariIni') // sesuaikan dengan relasi/scope jadwal kerja & non-libur
        ->chunkById(100, function ($users) {
            Notification::send($users, new PengingatPresensiNotification('presensi_masuk'));
        });
})->weekdays()->at('07:15')->timezone('Asia/Jakarta');

// Pengingat presensi keluar (hanya pegawai yang sudah masuk dan belum pulang)
Schedule::call(function () {
    User::whereHas('fcmTokens')
        ->whereHas('absensiHariIni', fn ($q) => $q->whereNotNull('jam_masuk')->whereNull('jam_keluar'))
        ->chunkById(100, function ($users) {
            Notification::send($users, new PengingatPresensiNotification('presensi_keluar'));
        });
})->weekdays()->at('15:55')->timezone('Asia/Jakarta');
```

### 4.7 Pembersihan Token Tidak Valid (Best Practice)
Dengarkan event `NotificationFailed` dari Laravel untuk menghapus token yang sudah *unregistered* / *expired* dari `user_fcm_tokens` agar tidak terus gagal saat pengiriman berikutnya.

---

## 5. Checklist Verifikasi Hand-over

- [ ] `POST /api/v1/auth/fcm-token` menerima `fcm_token` & `platform` dari Flutter dan mengembalikan `200 OK`.
- [ ] Trigger manual via Tinker (`$user->notify(new PengingatPresensiNotification('presensi_masuk'))`) memunculkan notifikasi di HP Android dalam kondisi foreground, background, maupun terminated.
- [ ] Mengetuk notifikasi `presensi_masuk` langsung membuka layar **Presensi Masuk** di Flutter.
- [ ] Mengetuk notifikasi `presensi_keluar` langsung membuka layar **Presensi Keluar** di Flutter.
- [ ] Mengetuk notifikasi `pengajuan_status` langsung membuka layar **Detail Pengajuan** sesuai `pengajuan_id`.
- [ ] Scheduler cron (`php artisan schedule:run`) dan queue worker aktif di server staging/produksi.
