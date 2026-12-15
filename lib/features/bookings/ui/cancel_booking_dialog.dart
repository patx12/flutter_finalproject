import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/core/utils/booking_cancellation.dart';
import 'package:orange_crush_mobile/data/models/models.dart';

const List<String> _quickReasons = [
  'Changed my mind',
  'Change of plans',
  'Found another vehicle',
  'Payment issue',
  'Booked by mistake',
  'Other',
];

/// Asks the customer to confirm a cancellation and returns the composed reason,
/// or `null` when they back out.
Future<String?> showCancelBookingDialog(
  BuildContext context, {
  required Booking booking,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _CancelBookingDialog(booking: booking),
  );
}

/// Shows the confirmation dialog and, if confirmed, releases the reservation.
/// Returns `true` when the booking was cancelled.
Future<bool> cancelBookingAsCustomer(
  BuildContext context, {
  required FirestoreService service,
  required Booking booking,
  ValueChanged<bool>? onBusyChanged,
}) async {
  final reason = await showCancelBookingDialog(context, booking: booking);
  if (reason == null) return false;

  onBusyChanged?.call(true);
  try {
    await service.cancelBooking(bookingId: booking.id, reason: reason);
    if (!context.mounted) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          BookingCancellation.needsRefundReview(booking.paidAmount)
              ? 'Reservation cancelled. The shop will review your refund.'
              : 'Reservation cancelled. The vehicle is available again.',
        ),
        backgroundColor: AppTheme.green,
      ),
    );
    return true;
  } catch (e) {
    if (!context.mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          e
              .toString()
              .replaceFirst('Exception: ', '')
              .replaceFirst('Bad state: ', ''),
        ),
        backgroundColor: AppTheme.red,
      ),
    );
    return false;
  } finally {
    onBusyChanged?.call(false);
  }
}

class _CancelBookingDialog extends StatefulWidget {
  const _CancelBookingDialog({required this.booking});

  final Booking booking;

  @override
  State<_CancelBookingDialog> createState() => _CancelBookingDialogState();
}

class _CancelBookingDialogState extends State<_CancelBookingDialog> {
  final TextEditingController _detailsController = TextEditingController();
  String _selectedReason = _quickReasons.first;
  String? _error;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  void _submit() {
    final details = _detailsController.text.trim();
    if (_selectedReason == 'Other' && details.isEmpty) {
      setState(() => _error = 'Please tell us why you are cancelling.');
      return;
    }

    final reason = details.isEmpty
        ? _selectedReason
        : '$_selectedReason — $details';
    Navigator.pop(context, reason);
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final paid = BookingCancellation.needsRefundReview(booking.paidAmount);
    final vehicleName = booking.vehicle.name.isNotEmpty
        ? booking.vehicle.name
        : 'your reservation';

    return AlertDialog(
      backgroundColor: AppTheme.dialog,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.red.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.cancel_outlined,
              color: AppTheme.red,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Cancel this booking?',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              booking.vehicle.name.isNotEmpty
                  ? '$vehicleName · ${_formatRange(booking)}'
                  : _formatRange(booking),
              style: const TextStyle(
                color: AppTheme.muted,
                fontSize: 12,
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Text(
              paid
                  ? 'The vehicle will be released immediately. Because a payment was already submitted, the shop will review your refund.'
                  : 'The vehicle will be released immediately and no payment is required.',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'WHY ARE YOU CANCELLING?',
              style: TextStyle(
                color: AppTheme.textDim,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickReasons.map((reason) {
                final selected = reason == _selectedReason;
                return ChoiceChip(
                  label: Text(
                    reason,
                    style: TextStyle(
                      fontSize: 12,
                      color: selected ? Colors.white : AppTheme.text,
                    ),
                  ),
                  selected: selected,
                  onSelected: (_) => setState(() {
                    _selectedReason = reason;
                    _error = null;
                  }),
                  backgroundColor: AppTheme.dialogField,
                  selectedColor: AppTheme.orange,
                  side: BorderSide(
                    color: selected ? AppTheme.orange : AppTheme.line,
                  ),
                  showCheckmark: false,
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _detailsController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Add details (optional)',
                hintStyle: const TextStyle(
                  color: AppTheme.textDim,
                  fontSize: 13,
                ),
                errorText: _error,
                filled: true,
                fillColor: AppTheme.dialogField,
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.orange),
                ),
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Keep booking',
            style: TextStyle(color: AppTheme.muted),
          ),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.red,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text(
            'Cancel booking',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  String _formatRange(Booking booking) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final start = booking.pickupDate;
    final end = booking.returnDate;
    return '${months[start.month - 1]} ${start.day} → ${months[end.month - 1]} ${end.day}';
  }
}
