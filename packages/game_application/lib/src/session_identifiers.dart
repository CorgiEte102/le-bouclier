import 'dart:io';
import 'dart:math';

final Random _idRng = Random();

String generateUid(String prefix) {
  final now = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
  final salt = _idRng.nextInt(1 << 20).toRadixString(36);
  return '${prefix}_$now$salt';
}

String generateMatchId() {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  return List.generate(
    6,
    (_) => alphabet[_idRng.nextInt(alphabet.length)],
  ).join();
}

Future<String> resolvePreferredHostAddress() async {
  try {
    final interfaces = await NetworkInterface.list(
      includeLoopback: false,
      type: InternetAddressType.IPv4,
    );
    for (final interface in interfaces) {
      for (final address in interface.addresses) {
        if (!address.isLoopback) {
          return address.address;
        }
      }
    }
  } catch (_) {
    // Fallback handled below.
  }
  return InternetAddress.loopbackIPv4.address;
}
