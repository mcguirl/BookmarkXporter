import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class PkcePair {
  const PkcePair({
    required this.verifier,
    required this.challenge,
    required this.state,
  });

  final String verifier;
  final String challenge;
  final String state;
}

String s256Challenge(String verifier) {
  final digest = sha256.convert(utf8.encode(verifier));
  return base64UrlEncode(digest.bytes).replaceAll('=', '');
}

PkcePair createPkcePair({Random? random}) {
  final rng = random ?? Random.secure();
  final verifier = _randomUrlSafe(64, rng);
  return PkcePair(
    verifier: verifier,
    challenge: s256Challenge(verifier),
    state: _randomUrlSafe(24, rng),
  );
}

String _randomUrlSafe(int length, Random random) {
  const alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
  return List.generate(
    length,
    (_) => alphabet[random.nextInt(alphabet.length)],
  ).join();
}
