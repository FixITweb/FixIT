/// An error whose message is written for the user and safe to show as is.
class AppException implements Exception {
  final String message;

  const AppException(this.message);

  @override
  String toString() => message;
}

/// One short sentence a user can understand, for any error.
/// Anything not written for users (parsing bugs, crashes) gets a generic line.
String userMessage(Object error) => error is AppException
    ? error.message
    : 'Something went wrong. Please try again.';
