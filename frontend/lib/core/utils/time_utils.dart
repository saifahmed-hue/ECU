/// Time parsing helpers for schedule calculations.
class TimeUtils {
  TimeUtils._();

  /// Converts an `HH:MM` string into total minutes from midnight.
  static int parseMinutes(dynamic value) {
    final parts = value.toString().split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}
