class XApiException implements Exception {
  XApiException(this.message, {this.statusCode, this.retryable = false});

  final String message;
  final int? statusCode;
  final bool retryable;

  @override
  String toString() => message;
}

class CreditsException extends XApiException {
  CreditsException()
    : super('Add X API credits, then export again.', statusCode: 402);
}

class BookmarkPermissionException extends XApiException {
  BookmarkPermissionException()
    : super(
        'Reconnect the account and approve bookmark access.',
        statusCode: 403,
      );
}

class RateLimitException extends XApiException {
  RateLimitException({this.resetEpochSeconds})
    : super('X rate-limited the export.', statusCode: 429, retryable: true);

  final int? resetEpochSeconds;
}

class UnauthorizedException extends XApiException {
  UnauthorizedException()
    : super('The X session expired. Sign in again.', statusCode: 401);
}
