import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';

/// Compact, single-month availability calendar.
///
/// The old version rendered two full months at once, which pushed the date
/// picker and the "Book Now" button off the screen. This version shows one
/// month with a clear "December 2026" header and previous/next arrows, and the
/// dates can be tapped to pick up/return days directly.
class AvailabilityCalendar extends StatefulWidget {
  final List<Map<String, dynamic>> bookings;
  final DateTime? selectedStart;
  final DateTime? selectedEnd;
  final ValueChanged<DateTime>? onDaySelected;
  final ValueChanged<DateTime>? onUnavailableDaySelected;

  const AvailabilityCalendar({
    super.key,
    required this.bookings,
    this.selectedStart,
    this.selectedEnd,
    this.onDaySelected,
    this.onUnavailableDaySelected,
  });

  @override
  State<AvailabilityCalendar> createState() => _AvailabilityCalendarState();
}

class _AvailabilityCalendarState extends State<AvailabilityCalendar> {
  static const List<String> _weekdays = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
  static const Set<String> _bookedStatuses = {
    'confirmed',
    'active',
    'ongoing',
    'rented',
    'ready_for_release',
    'partial_paid',
    'fully_paid',
    'completed',
    'awaiting_payment_verification',
    'awaiting_verification',
  };

  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    final base = widget.selectedStart ?? DateTime.now();
    _displayedMonth = DateTime(base.year, base.month);
  }

  @override
  void didUpdateWidget(covariant AvailabilityCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);

    // When dates are chosen from the full-screen picker, jump the compact
    // calendar to the month of the new pickup date.
    final start = widget.selectedStart;
    final previous = oldWidget.selectedStart;
    if (start == null) return;
    if (previous != null &&
        previous.year == start.year &&
        previous.month == start.month) {
      return;
    }

    final month = DateTime(start.year, start.month);
    if (!month.isBefore(_currentMonth) && !month.isAfter(_lastMonth)) {
      _displayedMonth = month;
    }
  }

  DateTime get _currentMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  DateTime get _lastMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month + 12);
  }

  bool get _canGoBack => _displayedMonth.isAfter(_currentMonth);

  bool get _canGoForward => _displayedMonth.isBefore(_lastMonth);

  void _changeMonth(int delta) {
    final next = DateTime(_displayedMonth.year, _displayedMonth.month + delta);
    if (next.isBefore(_currentMonth) || next.isAfter(_lastMonth)) return;
    setState(() => _displayedMonth = next);
  }

  @override
  Widget build(BuildContext context) {
    final monthLabel = DateFormat('MMMM yyyy').format(_displayedMonth);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Icon(Icons.event_available, color: AppTheme.orange, size: 18),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'VEHICLE AVAILABILITY',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDim,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.line),
          ),
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Previous month',
                    onPressed: _canGoBack ? () => _changeMonth(-1) : null,
                    icon: Icon(
                      Icons.chevron_left,
                      color: _canGoBack
                          ? AppTheme.orangeLight
                          : AppTheme.muted.withValues(alpha: 0.3),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      monthLabel.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                        color: AppTheme.orangeLight,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next month',
                    onPressed: _canGoForward ? () => _changeMonth(1) : null,
                    icon: Icon(
                      Icons.chevron_right,
                      color: _canGoForward
                          ? AppTheme.orangeLight
                          : AppTheme.muted.withValues(alpha: 0.3),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: _weekdays
                    .map(
                      (day) => Expanded(
                        child: Center(
                          child: Text(
                            day,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.muted,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 6),
              _buildMonthGrid(),
              const SizedBox(height: 12),
              _buildLegend(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMonthGrid() {
    final year = _displayedMonth.year;
    final month = _displayedMonth.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstDayOfWeek = DateTime(year, month, 1).weekday % 7; // Sunday = 0
    final totalCells = ((firstDayOfWeek + daysInMonth) / 7).ceil() * 7;

    return Column(
      children: List.generate(totalCells ~/ 7, (rowIndex) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Row(
            children: List.generate(7, (colIndex) {
              final index = rowIndex * 7 + colIndex;
              final day = index - firstDayOfWeek + 1;

              if (index < firstDayOfWeek || day > daysInMonth) {
                return const Expanded(child: SizedBox(height: 38));
              }

              return Expanded(child: _buildDayCell(DateTime(year, month, day)));
            }),
          ),
        );
      }),
    );
  }

  Widget _buildDayCell(DateTime date) {
    final status = _statusFor(date);
    final isPast = _isPast(date);
    final isStart = _isSameDay(date, widget.selectedStart);
    final isEnd = _isSameDay(date, widget.selectedEnd);
    final isSelected = isStart || isEnd;
    final isInRange = _isInsideRange(date);
    final isToday = _isSameDay(date, DateTime.now());
    final isUnavailable = isPast || status == 'booked' || status == 'hold';

    Color background = Colors.transparent;
    Color textColor = AppTheme.text;
    Border? border = Border.all(color: AppTheme.line);

    if (status == 'booked') {
      background = AppTheme.orange;
      textColor = Colors.white;
      border = null;
    } else if (status == 'hold') {
      background = Colors.blue;
      textColor = Colors.white;
      border = null;
    } else if (isInRange) {
      background = AppTheme.orange.withValues(alpha: 0.18);
      textColor = AppTheme.orangeLight;
      border = Border.all(color: AppTheme.orange.withValues(alpha: 0.35));
    }

    if (isSelected) {
      background = AppTheme.orange;
      textColor = Colors.white;
      border = Border.all(color: AppTheme.orangeLight, width: 1.6);
    }

    if (isPast) {
      if (isSelected) {
        background = AppTheme.orange.withValues(alpha: 0.45);
      }
      textColor = AppTheme.muted.withValues(alpha: 0.35);
      border = Border.all(color: AppTheme.line.withValues(alpha: 0.1));
    }

    if (isToday && !isSelected) {
      border = Border.all(
        color: AppTheme.orange.withValues(alpha: 0.8),
        width: 1.4,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: isUnavailable
              ? (widget.onUnavailableDaySelected == null
                    ? null
                    : () => widget.onUnavailableDaySelected!(date))
              : (widget.onDaySelected == null
                    ? null
                    : () => widget.onDaySelected!(date)),
          child: Container(
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              border: border,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLegend() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 6,
      children: [
        _legendItem(AppTheme.orange, 'Booked'),
        _legendItem(Colors.blue, 'On hold (10m)'),
        _legendItem(AppTheme.orangeLight, 'Selected'),
        _legendItem(AppTheme.line, 'Available'),
      ],
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 9.5, color: AppTheme.muted),
        ),
      ],
    );
  }

  String _statusFor(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);

    for (final booking in widget.bookings) {
      final rawStart = booking['pickupDate']?.toString();
      final rawEnd = booking['returnDate']?.toString();
      if (rawStart == null || rawEnd == null) continue;

      final start = DateTime.tryParse(rawStart);
      final end = DateTime.tryParse(rawEnd);
      if (start == null || end == null) continue;

      final s = DateTime(start.year, start.month, start.day);
      final e = DateTime(end.year, end.month, end.day);
      if (day.isBefore(s) || day.isAfter(e)) continue;

      final status = booking['status']?.toString().toLowerCase() ?? '';

      if (status == 'pending_payment') {
        final timestamp = booking['timestamp'];
        if (timestamp is Timestamp) {
          final diff = DateTime.now().difference(timestamp.toDate());
          if (diff.inMinutes < 10) return 'hold';
        }
        continue;
      }

      // A submitted payment proof means the customer has paid and secured the
      // dates (first come, first serve), so show them as booked.
      if (status == 'awaiting_approval') return 'booked';

      if (_bookedStatuses.contains(status)) return 'booked';
    }

    return 'available';
  }

  bool _isPast(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return date.isBefore(today);
  }

  bool _isSameDay(DateTime a, DateTime? b) {
    if (b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isInsideRange(DateTime date) {
    final start = widget.selectedStart;
    final end = widget.selectedEnd;
    if (start == null || end == null) return false;

    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    final d = DateTime(date.year, date.month, date.day);

    return d.isAfter(s) && d.isBefore(e);
  }
}
