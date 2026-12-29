import 'package:bookmark_xporter/auth/pkce.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('S256 challenge matches RFC 7636 appendix B', () {
    const verifier = 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk';
    expect(
      s256Challenge(verifier),
      'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
    );
  });

  test('createPkcePair returns unique verifier and state', () {
    final first = createPkcePair();
    final second = createPkcePair();
    expect(first.verifier.length, inInclusiveRange(43, 128));
    expect(first.state, isNot(second.state));
    expect(first.challenge, s256Challenge(first.verifier));
  });
}
