/// Shared date-overlap rules used by the booking flow and the
/// first-come-first-serve release logic.
class BookingOverlap {
  BookingOverlap._();

  /// Two rental ranges overlap when one starts before the other ends and ends
  /// after the other starts. Back-to-back rentals (one starts on the other's
  /// return date) do not overlap.
  static bool rangesOverlap(
    DateTime aStart,
    DateTime aEnd,
    DateTime bStart,
    DateTime bEnd,
  ) {
    return aStart.isBefore(bEnd) && aEnd.isAfter(bStart);
  }

  static DateTime? parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return DateTime(value.year, value.month, value.day);

    final raw = value.toString().trim();
    if (raw.isEmpty) return null;

    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }
}
