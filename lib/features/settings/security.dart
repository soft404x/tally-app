import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import '../../shared_widgets/common.dart';

class Security extends ChangeNotifier {
  final storage = const FlutterSecureStorage();
  bool enabled = false, bio = false, automatic = false, unlocked = false;
  DateTime? retryAfter;
  int failures = 0;
  Future<void> read() async {
    enabled = await storage.containsKey(key: 'pin');
    bio = enabled && await storage.read(key: 'bio') == '1';
    automatic = enabled && await storage.read(key: 'auto') != '0';
    retryAfter = DateTime.tryParse(await storage.read(key: 'retry') ?? '');
  }

  void lock() {
    if (unlocked && automatic) {
      unlocked = false;
      notifyListeners();
    }
  }

  Future<bool> verify(BuildContext c) async {
    if (!enabled) return true;
    if (retryAfter?.isAfter(DateTime.now()) ?? false) {
      c.notify(c.l.waitPin);
      return false;
    }
    final input = await fields(c, c.l.unlock, [c.l.pin], pin: true);
    if (input == null) return false;

    if (input.first != await storage.read(key: 'pin')) {
      if (++failures >= 5) {
        retryAfter = DateTime.now().add(const Duration(seconds: 30));
        await storage.write(key: 'retry', value: retryAfter!.toIso8601String());
        failures = 0;
      }
      if (c.mounted) {
        c.notify(failures == 0 ? c.l.waitPin : c.l.wrongPin);
      }
      return false;
    }
    failures = 0;
    return true;
  }

  Future<bool> authenticate(BuildContext c) async {
    final l = c.l;
    try {
      final auth = LocalAuthentication();
      if ((await auth.getAvailableBiometrics()).isNotEmpty) {
        return await auth.authenticate(
          localizedReason: l.useBio,
          biometricOnly: true,
        );
      }
    } on LocalAuthException {
      // The platform may have no enrollment or biometrics may be unavailable.
    }
    if (c.mounted) {
      c.notify(l.missingBio);
    }
    return false;
  }

  Future<void> enter(BuildContext c, {bool biometric = false}) async {
    if (biometric) {
      if (enabled && !bio) {
        c.notify(c.l.enableBio);
        return;
      }
      if (!await authenticate(c)) return;
    } else if (!await verify(c)) {
      return;
    }
    unlocked = true;
    notifyListeners();
  }

  Future<void> togglePin(BuildContext c) async {
    if (enabled) {
      if (!await verify(c)) return;
      await storage.delete(key: 'pin');
    } else {
      final values = await fields(c, c.l.newPin, [
        c.l.newPin,
        c.l.confirm,
      ], pin: true);
      if (values == null) return;
      await storage.write(key: 'bio', value: '0');
      await storage.write(key: 'auto', value: '1');
      await storage.write(key: 'pin', value: values.first);
    }
    await read();
    notifyListeners();
  }

  Future<void> toggle(BuildContext c, bool fingerprint) async {
    if (!enabled) {
      c.notify(c.l.enablePin);
      return;
    }

    if (!await verify(c)) return;
    if (!c.mounted) return;
    if (fingerprint && !bio && !await authenticate(c)) return;
    await storage.write(
      key: fingerprint ? 'bio' : 'auto',
      value: (fingerprint ? bio : automatic) ? '0' : '1',
    );
    await read();
    notifyListeners();
  }
}
