import '../security/pin_service.dart';

/// The signed-in teacher, as shown on screen ("Salaam, Saima!").
class TeacherProfile {
  const TeacherProfile({required this.name, required this.email});

  final String name;
  final String email;

  /// First word of the name, for short greetings.
  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  /// A readable name when the teacher only gave an email
  /// (`saima.rehman@school.pk` → `Saima Rehman`).
  static String nameFromEmail(String email) {
    final local = email.split('@').first;
    final words = local
        .split(RegExp(r'[._\-+0-9]+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase());
    final name = words.join(' ');
    return name.isEmpty ? 'Teacher' : name;
  }
}

/// Remembers the last teacher on this phone so the log-in screen can say
/// "Welcome back, Saima!" and fill in the email. Kept in the same secure
/// store as the PIN; never leaves the device.
class TeacherProfiles {
  TeacherProfiles(this._store);

  final PinStore _store;

  static const _nameKey = 'ilm_teacher_name';
  static const _emailKey = 'ilm_teacher_email';
  static const _tourKey = 'ilm_tour_seen';

  /// Whether the 1-minute tour was taken or closed on this phone.
  Future<bool> tourSeen() async => await _store.read(_tourKey) == '1';

  Future<void> markTourSeen() => _store.write(_tourKey, '1');

  Future<TeacherProfile?> read() async {
    final name = await _store.read(_nameKey);
    final email = await _store.read(_emailKey);
    if (name == null || email == null) return null;
    return TeacherProfile(name: name, email: email);
  }

  Future<void> write(TeacherProfile profile) async {
    await _store.write(_nameKey, profile.name);
    await _store.write(_emailKey, profile.email);
  }

  /// "Not you?" on the log-in screen.
  Future<void> clear() async {
    await _store.delete(_nameKey);
    await _store.delete(_emailKey);
  }
}
