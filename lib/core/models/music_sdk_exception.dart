class MusicSdkException implements Exception {
  const MusicSdkException(
    this.message, {
    this.retryable = false,
    this.expired = false,
    this.authenticationRequired = false,
    this.deviceRegistrationRequired = false,
    this.responseUnconfirmed = false,
    this.code,
  });
  final String message;
  final bool retryable;
  final bool expired;
  final bool authenticationRequired;
  final bool deviceRegistrationRequired;

  /// No definitive server response; a dispatched mutation may have happened.
  final bool responseUnconfirmed;
  final int? code;

  @override
  String toString() => message;
}

class StaleSessionException extends MusicSdkException {
  const StaleSessionException() : super('账号已切换，请重试');
}
