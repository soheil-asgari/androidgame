/// Formats numbers with Persian (Eastern Arabic-Indic) digits.
abstract final class PersianDigits {
  static const String _latin = '0123456789';
  static const String _persian = '۰۱۲۳۴۵۶۷۸۹';
  static final RegExp _digit = RegExp('[0-9]');

  static String format(Object value) {
    return value.toString().replaceAllMapped(
      _digit,
      (match) => _persian[_latin.indexOf(match[0]!)],
    );
  }

  /// `m:ss` for a number of seconds, e.g. 90 -> `۱:۳۰`.
  static String clock(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '${format(minutes)}:${format(seconds)}';
  }
}
