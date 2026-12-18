/// App configuration. Values can be overridden at build/run time with
/// `--dart-define`, so no code change is needed to switch environments:
///
///   flutter run                                   → fake in-memory data (default)
///   flutter run --dart-define=USE_FAKE_API=false \
///               --dart-define=BASE_URL=https://api.your-hospital.com/v1
///   flutter build apk --release --dart-define=USE_FAKE_API=false \
///               --dart-define=BASE_URL=https://api.your-hospital.com/v1
///
/// true  = fake in-memory data (works with no backend)
/// false = real REST API through [ApiMapssRepository]
const bool kUseFakeApi = bool.fromEnvironment('USE_FAKE_API', defaultValue: true);

/// Base URL of your backend, INCLUDING the `/api/v1` base path
/// (used when kUseFakeApi == false).
const String kBaseUrl =
    String.fromEnvironment('BASE_URL', defaultValue: 'https://api.example.com/api/v1');

/// Search text used by the "Directions" button (opens Google Maps).
/// Replace with the exact hospital address or "lat,lng" if you have it.
const String kHospitalMapQuery = String.fromEnvironment(
  'HOSPITAL_MAP_QUERY',
  defaultValue: 'October 6 University Hospital, 6th of October City, Giza, Egypt',
);

/// Backend contract: rescheduling (POST /appointments/{id}/reschedule) is
/// allowed for staff roles only (R, C, A), not for the patient. Keep this
/// `false` in the patient app; the flow code is kept in case the contract changes.
const bool kPatientCanReschedule = false;

/// Seconds before the OTP "Resend code" link becomes active
/// (sign-up verification and forgot-password).
const int kOtpResendSeconds = 60;

/// How often the live queue refreshes, in seconds.
const int kQueuePollSeconds = 5;

/// Features that exist in the app but are NOT in the backend spec v1.0 (60
/// endpoints). They stay on for the demo (fake) data and are hidden when the
/// real API is used. Flip to `true` once the backend adds them.
const bool kLiveQueueSupported = kUseFakeApi; // GET /appointments/{id}/queue
const bool kPatientNotificationsSupported = kUseFakeApi; // patient inbox
const bool kAccountDeletionSupported = kUseFakeApi; // DELETE account
