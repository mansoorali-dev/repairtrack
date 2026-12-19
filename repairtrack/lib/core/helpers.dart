import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// A business-rule or user-facing error. The UI shows [message] as is.
class DomainException implements Exception {
  DomainException(this.message);
  final String message;
  @override
  String toString() => message;
}

String money(double v) => 'Rs ${v.toStringAsFixed(0)}';

String dateTimeText(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

/// Short code the customer uses to follow a repair, e.g. RT-K7M2Q9XA.
/// Letters/digits without look-alikes; 8 random characters (about 40 bits).
String generateTrackingCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final r = Random.secure();
  return 'RT-${List.generate(8, (_) => chars[r.nextInt(chars.length)]).join()}';
}

/// Converts 03xx... to 92 3xx... as WhatsApp links need a country code.
String whatsappNumber(String phone) {
  var d = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('0')) d = '92${d.substring(1)}';
  return d;
}

/// Copies a picked photo into app storage so it survives cache clean-ups.
Future<String> keepPhoto(String pickedPath) async {
  final dir = await getApplicationDocumentsDirectory();
  final dest = p.join(dir.path, 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg');
  await File(pickedPath).copy(dest);
  return dest;
}
