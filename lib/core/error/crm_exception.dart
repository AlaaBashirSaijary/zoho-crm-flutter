/// Base class for every error the UI may need to show.
class CrmException implements Exception {
  const CrmException(this.message, {this.code});
  final String message;
  final String? code;
  @override
  String toString() => message;
}

/// The refresh token is missing, revoked or invalid: the user must reconnect.
class AuthException extends CrmException {
  const AuthException(super.message, {super.code});
}
