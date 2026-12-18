# MAPSS — Medical Appointment & Patient Scheduling System

تطبيق Flutter لحجز مواعيد مستشفى جامعة 6 أكتوبر (Android / iOS).
Flutter · flutter_bloc · Dio · عربي + English (RTL).

## التشغيل

```bash
flutter pub get
flutter run                       # بيانات تجريبية (Fake) — من غير backend
```

الإعدادات بتتغير من غير تعديل كود، عن طريق `--dart-define`:

```bash
flutter run \
  --dart-define=USE_FAKE_API=false \
  --dart-define=BASE_URL=https://api.your-hospital.com/api/v1 \
  --dart-define=HOSPITAL_MAP_QUERY="30.0131,31.2089"      # اختياري: مكان زر Directions
```

| المتغير | الافتراضي | المعنى |
|---|---|---|
| `USE_FAKE_API` | `true` | `true` = بيانات داخل التطبيق، `false` = الـ REST API الحقيقي |
| `BASE_URL` | `https://api.example.com/api/v1` | عنوان الـ backend (مع `/api/v1`) |
| `HOSPITAL_MAP_QUERY` | اسم المستشفى | بحث/إحداثيات Google Maps |

## بيانات الـ Demo (Fake)

- كل email/ID وباسورد 6+ حروف بيدخل. أي كود SMS من 6 أرقام صحيح (استعادة كلمة المرور).
- أول موعد (Dr. Sara Mahmoud) **النهاردة** → الـ Live queue بيتحرك كل ~10 ثواني لحد ما يبقى دورك (Demo بس).
- في الحجز (فترة الصباح): `10:45` = "الميعاد اتحجز"، `11:30` = "مشكلة اتصال" (الطلب وصل والرد ضاع).
- Dr. Laila Adel إجازة يوم الجمعة ("Fully booked").

## الـ Release

```bash
# 1) مفتاح التوقيع (مرة واحدة)
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
# 2) انسخ android/key.properties.example → android/key.properties واملأه
# 3)
flutter build appbundle --release --dart-define=USE_FAKE_API=false --dart-define=BASE_URL=https://.../api/v1
```

- بدون `key.properties` الـ release بيتوقّع بمفتاح الـ debug (للتجربة المحلية بس — **ما تنشرهوش**).
- الـ applicationId / bundle id هو `com.o6u.mapss` — غيّره قبل النشر لو عندك id تاني (Android: `android/app/build.gradle.kts` + مكان `MainActivity.kt`، iOS: Xcode).

## الـ Backend (API Endpoints Specification v1.0)

التطبيق متظبط على ملف **API Endpoints Specification v1.0** (Node / Express / MongoDB، الـ base path هو `/api/v1`، و`Authorization: Bearer <accessToken>`). كل الـ endpoints في `lib/data/repositories/api_mapss_repository.dart`:

```
POST /auth/register | /auth/login | /auth/refresh | /auth/logout
POST /auth/forgot-password {phone} | /auth/reset-password {phone, otp, newPassword}
POST /auth/change-password        GET /auth/me
GET|PATCH /patients/me
GET /specialties | /doctors?specialtyId= | /availability?doctorId=&date=
POST /appointments {shiftId}      GET /appointments/me
POST /appointments/{id}/cancel    POST /appointments/{id}/reschedule   (موظفين فقط)
```

- **الحجز بالـ Shift**: الباك إند بيحجز *شيفت* له سعة، مش ميعاد بالدقيقة. التطبيق بيعرض كل شيفت فيه أماكن فاضية كـ"ميعاد" (وقت بداية الشيفت)، وبيفرّقهم صباحي/مسائي حسب الساعة، وبيبعت `shiftId` عند الحجز.
- **التوكن**: الـ login بيرجّع `accessToken` + `refreshToken`. لو الـ access انتهى (401) التطبيق بيجدّده تلقائياً عن طريق `/auth/refresh` ويعيد الطلب؛ لو الـ refresh فشل بيرجع لشاشة الدخول. "Remember me" بيحفظ الاتنين في التخزين المشفّر.
- **التسجيل**: `register` بياخد الاسم، الرقم القومي، الموبايل، الباسورد، وبعدها التطبيق بيسجّل دخول المريض لوحده (مفيش OTP في التسجيل). باقي الحقول (الإيميل، النوع، تاريخ الميلاد، فصيلة الدم) بتتحفظ بـ `PATCH /patients/me` — لو الباك إند رفضها التسجيل نفسه مش بيفشل.
- **استعادة كلمة المرور**: خطوتين بس — `forgot-password` ثم شاشة واحدة فيها كود الـ SMS والباسورد الجديد → `reset-password`.
- **الإلغاء**: المريض ما يقدرش يلغي قبل أقل من ساعتين من الشيفت (`400`) — رسالة السيرفر بتظهر للمستخدم. `409` عند الحجز = الشيفت اتملى أو الحجز مكرر.
- **انقطاع الاتصال أثناء الحجز**: مفيش `by-request` ولا `Idempotency-Key`؛ التطبيق بيدوّر على الحجز في `GET /appointments/me` (حجز نشط على نفس الشيفت) قبل ما يسمح بحجز تاني.
- أي `401` بعد فشل التجديد = انتهت الجلسة → التطبيق بيرجع لشاشة الدخول لوحده.
- **أسماء الحقول**: الـ API Contract لسه ما اتسلّمش، فأسماء الحقول المبعوتة (`fullName`, `phone`, `nationalId`, `otp`, `newPassword`, `shiftId` ...) متجمعة في كلاس `_F` أول الملف — غيّرها هناك لو الـ Contract مختلف. الردود بتتقرا بمرونة (`id`/`_id`، camelCase/snake_case، `{data: ...}`) — راجع `lib/data/api_json.dart`.

### ميزات موجودة في التطبيق ومش في الـ Spec

الطابور المباشر، إشعارات المريض، وحذف الحساب **شغّالين في وضع الـ Demo بس** ومخفيين لما `USE_FAKE_API=false`. لتفعيلهم بعد ما الباك إند يضيفهم: غيّر `kLiveQueueSupported` / `kPatientNotificationsSupported` / `kAccountDeletionSupported` في `lib/core/config.dart`.
- إعادة الجدولة للموظفين بس (`kPatientCanReschedule = false`).

## الاختبارات

```bash
flutter test
```

`test/` فيه: validators/dates، `BookingBloc` (slot taken / connection lost / retry بنفس الـ requestId / status check)، `FakeMapssRepository`، و`api_repository_test.dart` (الشيفتات → مواعيد، الحجز بالـ `shiftId`، `409`، تجديد التوكن، وقراءة JSON الباك إند).

## غير منفّذ (محتاج إعدادات خارجية)

- **Push notifications** (FCM): محتاج مشروع Firebase وملفات `google-services.json` / `GoogleService-Info.plist`. الإشعارات الحالية داخل التطبيق (شاشة Notifications).
- **Crash reporting**: وصّل Sentry/Crashlytics في `main.dart` عن طريق `AppLog.reporter`.
- **Biometric / app lock**: محتاج تصميم.
- **Terms/Privacy**: النص في `register_screen.dart` ملخص — استبدله بنص المستشفى الرسمي.
- **Pagination**: التطبيق بيبعت `limit=100` بس؛ لو الأعداد كبرت لازم تحميل بالصفحات (`?page=`).
