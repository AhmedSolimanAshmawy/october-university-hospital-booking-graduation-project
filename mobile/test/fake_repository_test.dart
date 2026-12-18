import 'package:flutter_test/flutter_test.dart';
import 'package:mappss2/core/dates.dart';
import 'package:mappss2/data/local/session_storage.dart';
import 'package:mappss2/data/models/appointment.dart';
import 'package:mappss2/data/repositories/fake_mapss_repository.dart';
import 'package:mappss2/data/repositories/mapss_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late FakeMapssRepository repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repo = FakeMapssRepository(await SessionStorage.create());
  });

  test('cancelling an upcoming appointment marks it cancelled', () async {
    final before = await repo.getAppointments();
    final target = before.firstWhere((a) => a.isUpcoming);
    await repo.cancelAppointment(target.id);
    final after = await repo.getAppointments();
    expect(after.firstWhere((a) => a.id == target.id).status, AppointmentStatus.cancelled);
  });

  test('a finished appointment cannot be cancelled', () async {
    final done = (await repo.getAppointments())
        .firstWhere((a) => a.status == AppointmentStatus.completed);
    expect(repo.cancelAppointment(done.id), throwsA(isA<AppException>()));
  });

  test('the live queue advances until it is the patient\'s turn', () async {
    var turn = false;
    for (var i = 0; i < 10 && !turn; i++) {
      turn = (await repo.getQueue('a1')).isMyTurn;
    }
    expect(turn, isTrue);
  });

  test('profile can be edited', () async {
    final p = await repo.updateProfile(
      name: 'Mariam Ali',
      email: 'mariam.ali@gmail.com',
      mobile: '01012345678',
      gender: 'female',
      birthDate: DateTime(1999, 1, 2),
    );
    expect(p.name, 'Mariam Ali');
    final saved = await repo.getProfile();
    expect(saved.mobile, '01012345678');
    expect(saved.email, 'mariam.ali@gmail.com');
    expect(saved.birthDate, DateTime(1999, 1, 2));
    expect(saved.bloodType, ''); // optional
  });

  test('registering keeps every field, and the age comes from the birth date', () async {
    await repo.register(
      name: 'Ahmed Samy',
      email: 'ahmed.samy@gmail.com',
      mobile: '01112345678',
      nationalId: '30006150101234',
      gender: 'male',
      birthDate: DateTime(2000, 6, 15),
      bloodType: 'O+',
      password: 'Abcdef12',
    );
    final p = await repo.getProfile();
    expect(p.gender, 'male');
    expect(p.nationalId, '30006150101234');
    expect(p.bloodType, 'O+');
    expect(p.age, ageFromBirthDate(DateTime(2000, 6, 15)));
  });

  test('forgot password: SMS code + new password', () async {
    await repo.requestPasswordReset('01012345678');
    await repo.resetPassword(
        mobile: '01012345678', code: '123456', newPassword: 'Abcdef12');
    expect(
      () => repo.resetPassword(mobile: '01012345678', code: '12', newPassword: 'Abcdef12'),
      throwsA(isA<AppException>()),
    );
  });

  test('notifications can be marked as read', () async {
    expect((await repo.getNotifications()).any((n) => !n.read), isTrue);
    await repo.markNotificationsRead();
    expect((await repo.getNotifications()).every((n) => n.read), isTrue);
  });
}
