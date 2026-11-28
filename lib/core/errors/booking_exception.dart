/// A user-facing booking problem (slot taken, time passed, etc.).
///
/// [toString] returns just the message, so it never shows an
/// "Exception:" prefix if it ends up in a snackbar.
class BookingException implements Exception {
  final String message;

  const BookingException(this.message);

  @override
  String toString() => message;
}
