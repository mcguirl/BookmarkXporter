class TokenSet {
  const TokenSet({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAtEpochMs,
  });

  final String accessToken;
  final String? refreshToken;
  final int expiresAtEpochMs;

  bool get isExpired =>
      DateTime.now().millisecondsSinceEpoch >= expiresAtEpochMs - 60000;

  Map<String, Object?> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresAtEpochMs': expiresAtEpochMs,
  };

  factory TokenSet.fromJson(Map<String, Object?> json) {
    return TokenSet(
      accessToken: json['accessToken']! as String,
      refreshToken: json['refreshToken'] as String?,
      expiresAtEpochMs: json['expiresAtEpochMs']! as int,
    );
  }

  factory TokenSet.fromTokenResponse(Map<String, Object?> json) {
    final expiresIn = json['expires_in'] as int? ?? 7200;
    return TokenSet(
      accessToken: json['access_token']! as String,
      refreshToken: json['refresh_token'] as String?,
      expiresAtEpochMs:
          DateTime.now().millisecondsSinceEpoch + (expiresIn * 1000),
    );
  }
}
