import 'dart:convert';

import '../security/pin_service.dart';

/// A parent or guardian the school may contact about a child.
class ParentContact {
  const ParentContact({
    this.name = '',
    this.phone = '',
    this.email = '',
    this.language = 'ur',
    this.mayContact = false,
  });

  final String name;
  final String phone;
  final String email;

  /// 'ur' or 'en': the language the message is written in.
  final String language;

  /// Ticked only when the consent form says the parent may be contacted.
  final bool mayContact;

  Map<String, Object> toJson() => {
    'name': name,
    'phone': phone,
    'email': email,
    'language': language,
    'may_contact': mayContact,
  };

  factory ParentContact.fromJson(Map<String, Object?> json) => ParentContact(
    name: json['name'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    email: json['email'] as String? ?? '',
    language: json['language'] as String? ?? 'ur',
    mayContact: json['may_contact'] as bool? ?? false,
  );
}

/// How a parent was told.
enum NoticeChannel { whatsapp, email }

/// "Parent notified on 2 Dec via WhatsApp" (synced to the dashboard later).
class ParentNotice {
  const ParentNotice({required this.channel, required this.at});

  final NoticeChannel channel;
  final DateTime at;
}

/// Parent contacts, kept encrypted on the phone (same secure store as the
/// PIN) and only with consent.
class ParentContacts {
  ParentContacts(this._store);

  final PinStore _store;

  static String _key(String childId) => 'ilm_parent_$childId';

  Future<ParentContact?> read(String childId) async {
    final raw = await _store.read(_key(childId));
    if (raw == null) return null;
    return ParentContact.fromJson(
      (jsonDecode(raw) as Map).cast<String, Object?>(),
    );
  }

  Future<void> write(String childId, ParentContact contact) =>
      _store.write(_key(childId), jsonEncode(contact.toJson()));
}

/// The message to parents. Same wording as the web dashboard
/// (`backend/dashboard/services.py`, `docs/content/parent-message.md`):
/// an invitation to talk, never a score, label or diagnosis.
abstract final class ParentMessage {
  static const defaultDay = {'en': 'this week', 'ur': 'اس ہفتے'};

  static String body({
    required String language,
    required String parent,
    required String child,
    required String teacher,
    required String className,
    String? day,
  }) {
    final when = (day == null || day.trim().isEmpty)
        ? defaultDay[language] ?? defaultDay['en']!
        : day.trim();
    final p = parent.trim();
    if (language == 'ur') {
      final hello = p.isEmpty ? 'السلام علیکم۔' : 'السلام علیکم $p۔';
      return '$hello یہ پیغام $teacher ($className) کی طرف سے ہے۔ '
          'ہم $child کی پڑھائی کے بارے میں آپ سے مختصر ملاقات کرنا چاہتے ہیں۔ '
          'براہ کرم $when اسکول تشریف لائیں، یا وقت طے کرنے کے لیے اس پیغام کا جواب دیں۔ '
          'پریشانی کی کوئی بات نہیں۔ شکریہ۔';
    }
    final hello = p.isEmpty ? 'Assalam-o-Alaikum.' : 'Assalam-o-Alaikum $p.';
    return '$hello This is $teacher ($className). '
        "We would like to meet you briefly about $child's reading. "
        'Please visit the school $when, or reply to this message to choose a time. '
        'There is nothing to worry about. Thank you.';
  }

  static String subject({required String language, required String child}) =>
      language == 'ur'
      ? '$child کی پڑھائی کے بارے میں'
      : "About $child's reading";

  /// Pakistani mobile number in international form without "+"
  /// (`0300 1234567` → `923001234567`), or null if it is not one.
  static String? normaliseMobile(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('0092')) digits = digits.substring(2);
    if (digits.length == 11 && digits.startsWith('03')) {
      digits = '92${digits.substring(1)}';
    } else if (digits.length == 10 && digits.startsWith('3')) {
      digits = '92$digits';
    }
    return RegExp(r'^923\d{9}$').hasMatch(digits) ? digits : null;
  }

  static bool isEmail(String raw) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(raw.trim());

  /// Opens WhatsApp with the number and message filled in; the teacher
  /// still presses send.
  static Uri whatsapp(String mobile, String text) => Uri.https(
    'wa.me',
    '/$mobile',
    {'text': text},
  );

  static Uri email(String to, String subject, String body) => Uri(
    scheme: 'mailto',
    path: to.trim(),
    query: 'subject=${Uri.encodeComponent(subject)}'
        '&body=${Uri.encodeComponent(body)}',
  );
}
