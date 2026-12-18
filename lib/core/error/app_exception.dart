sealed class AppException implements Exception {
  const AppException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

final class ValidationException extends AppException {
  const ValidationException(super.message, [super.cause]);
}

final class DatabaseIntegrityException extends AppException {
  const DatabaseIntegrityException(super.message, [super.cause]);
}

final class NotFoundException extends AppException {
  const NotFoundException(super.message, [super.cause]);
}

final class BackupException extends AppException {
  const BackupException(super.message, [super.cause]);
}

final class AuthenticationException extends AppException {
  const AuthenticationException(super.message, [super.cause]);
}

final class SecurityException extends AppException {
  const SecurityException(super.message, [super.cause]);
}
