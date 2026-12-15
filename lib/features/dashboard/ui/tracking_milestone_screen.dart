import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/core/utils/booking_cancellation.dart';
import 'package:orange_crush_mobile/data/models/models.dart';
import 'package:orange_crush_mobile/features/bookings/ui/cancel_booking_dialog.dart';

class TrackingMilestoneScreen extends StatefulWidget {
  final Booking booking;
  const TrackingMilestoneScreen({super.key, required this.booking});

  @override
  State<TrackingMilestoneScreen> createState() =>
      _TrackingMilestoneScreenState();
}

class _TrackingMilestoneScreenState extends State<TrackingMilestoneScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _refController = TextEditingController();
  bool _isUploading = false;
  bool _isCancelling = false;
  XFile? _selectedImage;
  String? _lastStatus;

  @override
  void dispose() {
    _refController.dispose();
    super.dispose();
  }

  Future<void> _pickReceiptImage() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (image != null) {
      setState(() => _selectedImage = image);
    }
  }

  Future<void> _submitPaymentProof(Booking currentBooking) async {
    final ref = _refController.text.trim();
    if (ref.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Please enter the GCash reference number.'),
          backgroundColor: AppTheme.yellow,
        ),
      );
      return;
    }

    if (_selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Please choose a receipt file to upload.'),
          backgroundColor: AppTheme.yellow,
        ),
      );
      return;
    }

    setState(() => _isUploading = true);

    try {
      await _firestoreService.submitPayment(
        bookingId: currentBooking.id,
        amount: currentBooking.totalAmount,
        reference: ref,
        filePath: _selectedImage!.path,
      );

      if (!mounted) return;
      setState(() {
        _isUploading = false;
        _selectedImage = null;
        _refController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '✅ Payment proof uploaded! Status changed to Awaiting Approval.',
          ),
          backgroundColor: AppTheme.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Upload failed: $e'),
          backgroundColor: AppTheme.red,
        ),
      );
    }
  }

  Future<void> _cancelBooking(Booking booking) async {
    await cancelBookingAsCustomer(
      context,
      service: _firestoreService,
      booking: booking,
      onBusyChanged: (busy) {
        if (!mounted) return;
        setState(() => _isCancelling = busy);
      },
    );
  }

  int _getMilestoneIndex(String status) {
    switch (status.toLowerCase()) {
      case 'pending_payment':
        return 0;
      case 'awaiting_approval':
      case 'awaiting_payment_verification':
      case 'awaiting_verification':
        return 1;
      case 'confirmed':
      case 'ready_for_release':
        return 2;
      case 'active':
      case 'ongoing':
      case 'rented':
        return 3;
      case 'completed':
        return 4;
      default:
        return 0;
    }
  }

  String _formatDateRange(DateTime start, DateTime end) {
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
    return '${months[start.month - 1]} ${start.day} - ${months[end.month - 1]} ${end.day}, ${end.year}';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Booking>(
      stream: _firestoreService.getBookingStream(widget.booking.id),
      initialData: widget.booking,
      builder: (context, snapshot) {
        final booking = snapshot.data ?? widget.booking;
        final currentStep = _getMilestoneIndex(booking.status);
        final isCancelled =
            booking.status == 'cancelled' || booking.status == 'rejected';

        // BB-CUST007: surface Firestore status changes as a notification
        // without requiring the customer to refresh the screen.
        final previousStatus = _lastStatus;
        if (previousStatus == null) {
          _lastStatus = booking.status;
        } else if (previousStatus != booking.status) {
          _lastStatus = booking.status;
          final isFirstCome =
              booking.status == 'cancelled' &&
              (booking.cancellationReason ?? '').toLowerCase().contains(
                'first come',
              );
          final isSelfCancelled =
              booking.status == 'cancelled' &&
              (booking.cancellationReason ?? '').toLowerCase().contains(
                BookingCancellation.customerMarker.toLowerCase(),
              );
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  isSelfCancelled
                      ? '✅ You cancelled this reservation. The vehicle is available again.'
                      : (isFirstCome
                            ? '⏱️ Another customer paid first — this reservation was released.'
                            : '🔔 Booking status updated to ${booking.status.replaceAll('_', ' ').toUpperCase()}'),
                ),
                backgroundColor: isSelfCancelled
                    ? AppTheme.orange
                    : (isCancelled ? AppTheme.red : AppTheme.green),
              ),
            );
          });
        }

        return Scaffold(
          backgroundColor: AppTheme.darkBg,
          appBar: AppBar(
            title: const Text(
              'Milestone Tracker',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── MILESTONE TRACKER STEPPER (Wireframe Page 10) ──
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.darkCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: Text(
                          'Milestone Tracker',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildStepperRow(currentStep, isCancelled),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── BOOKING DETAILS CARD (Wireframe Page 10) ──
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.darkCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Vehicle Image Thumbnail
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          height: 160,
                          width: double.infinity,
                          child: _buildVehicleImage(booking.vehicle.imageUrl),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        booking.vehicle.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      const Divider(color: AppTheme.line),
                      const SizedBox(height: 8),
                      // Booking ID
                      Row(
                        children: [
                          const Text(
                            'Booking ID:',
                            style: TextStyle(
                              color: AppTheme.muted,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              () {
                                var id = booking.id.toUpperCase();
                                if (id.startsWith('#')) id = id.substring(1);
                                if (!id.startsWith('OC')) id = 'OC-$id';
                                return '#$id';
                              }(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Dates
                      Row(
                        children: [
                          const Text(
                            'Dates:',
                            style: TextStyle(
                              color: AppTheme.muted,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _formatDateRange(
                                booking.pickupDate,
                                booking.returnDate,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontSize: 13,
                              ),
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Total Amount
                      Row(
                        children: [
                          const Text(
                            'Total Amount:',
                            style: TextStyle(
                              color: AppTheme.muted,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '₱${booking.totalAmount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: AppTheme.orangeLight,
                                fontSize: 18,
                              ),
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Status Badge
                      Row(
                        children: [
                          const Text(
                            'Current Status:',
                            style: TextStyle(
                              color: AppTheme.muted,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: _buildStatusBadge(booking.status),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── UPLOAD PAYMENT PROOF SECTION (Wireframe Page 10) ──
                if (booking.status == 'pending_payment' && !isCancelled) ...[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.darkCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.orange.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.upload_file,
                              color: AppTheme.orange,
                              size: 22,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Upload Payment Proof (e.g., receipt)',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Send payment via GCash outside the app, enter the reference number, and upload your receipt screenshot.',
                          style: TextStyle(color: AppTheme.muted, fontSize: 12),
                        ),
                        const SizedBox(height: 16),

                        // GCash Reference Number Input
                        const Text(
                          'GCASH REFERENCE NUMBER',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _refController,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: 'e.g. 9021831203',
                            hintStyle: const TextStyle(
                              color: Colors.white24,
                              fontSize: 13,
                            ),
                            filled: true,
                            fillColor: AppTheme.darkBg,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: AppTheme.line,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: AppTheme.line,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: AppTheme.orange,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Image Preview or Choose File Button
                        if (_selectedImage != null) ...[
                          Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.file(
                                  File(_selectedImage!.path),
                                  height: 160,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                top: 6,
                                right: 6,
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedImage = null),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ] else ...[
                          OutlinedButton.icon(
                            onPressed: _pickReceiptImage,
                            icon: const Icon(
                              Icons.receipt_outlined,
                              color: AppTheme.orangeLight,
                              size: 20,
                            ),
                            label: const Text('Choose File'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.orangeLight,
                              side: const BorderSide(
                                color: AppTheme.orange,
                                width: 1.2,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Submit Button
                        ElevatedButton(
                          onPressed: _isUploading
                              ? null
                              : () => _submitPaymentProof(booking),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.orange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: _isUploading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Submit Payment Proof',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ] else if (booking.status == 'awaiting_approval' ||
                    booking.status == 'awaiting_payment_verification') ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.yellow.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.yellow.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.hourglass_top_rounded,
                          color: AppTheme.yellow,
                          size: 28,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Awaiting Approval',
                                style: TextStyle(
                                  color: AppTheme.yellow,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Your payment proof has been submitted. The shop administrator will verify and confirm your booking.',
                                style: TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (booking.status == 'confirmed') ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.green.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.green,
                          size: 28,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Booking Confirmed!',
                                style: TextStyle(
                                  color: AppTheme.green,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Your payment has been verified. Please proceed to the collection depot for pickup inspection and vehicle release.',
                                style: TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (booking.status == 'active' ||
                    booking.status == 'ongoing') ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.orange.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.vpn_key_rounded,
                          color: AppTheme.orange,
                          size: 28,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Active Rental',
                                style: TextStyle(
                                  color: AppTheme.orangeLight,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Pickup inspection complete and vehicle released. Drive safely and return at the scheduled return date.',
                                style: TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (booking.status == 'completed') ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.teal.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.teal.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.flag_rounded, color: Colors.teal, size: 28),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Rental Completed',
                                style: TextStyle(
                                  color: Colors.tealAccent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Return inspection completed. The vehicle has been safely returned. Thank you for choosing OrangeCrush!',
                                style: TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (isCancelled) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.red.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          (booking.cancellationReason ?? '')
                                  .toLowerCase()
                                  .contains('first come')
                              ? Icons.timer_outlined
                              : Icons.cancel_outlined,
                          color: AppTheme.red,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (booking.cancellationReason ?? '')
                                        .toLowerCase()
                                        .contains('first come')
                                    ? 'Reservation Released'
                                    : 'Booking Cancelled',
                                style: const TextStyle(
                                  color: AppTheme.red,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                booking.cancellationReason ??
                                    booking.notes ??
                                    'This booking was cancelled.',
                                style: const TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // ── CUSTOMER CANCELLATION ──
                if (!isCancelled &&
                    BookingCancellation.canCancel(booking.status)) ...[
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed: _isCancelling
                        ? null
                        : () => _cancelBooking(booking),
                    icon: _isCancelling
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.red,
                            ),
                          )
                        : const Icon(
                            Icons.close_rounded,
                            color: AppTheme.red,
                            size: 18,
                          ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.red,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(
                        color: AppTheme.red.withValues(alpha: 0.5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    label: Text(
                      _isCancelling ? 'Cancelling...' : 'Cancel this booking',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Changed your mind? You can release the reservation any time before the vehicle is handed over to you.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.muted,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStepperRow(int currentStep, bool isCancelled) {
    final stages = [
      'Pending\nPayment',
      'Awaiting\nApproval',
      'Confirmed',
      'Active',
      'Completed',
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var stepIndex = 0; stepIndex < stages.length; stepIndex++) ...[
          if (stepIndex > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(top: 15),
                color: (!isCancelled && currentStep > stepIndex - 1)
                    ? AppTheme.orange
                    : AppTheme.line,
              ),
            ),
          Expanded(
            flex: 2,
            child: Builder(
              builder: (context) {
                final isCompleted = !isCancelled && currentStep >= stepIndex;
                final isCurrent = !isCancelled && currentStep == stepIndex;

                return Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isCompleted
                            ? AppTheme.orange
                            : (isCancelled
                                  ? AppTheme.red.withValues(alpha: 0.2)
                                  : AppTheme.darkBg),
                        border: Border.all(
                          color: isCurrent
                              ? AppTheme.orangeLight
                              : (isCompleted ? AppTheme.orange : AppTheme.line),
                          width: isCurrent ? 2.5 : 1.5,
                        ),
                      ),
                      child: Center(
                        child: isCompleted && currentStep > stepIndex
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 16,
                              )
                            : Text(
                                '${stepIndex + 1}',
                                style: TextStyle(
                                  color: isCompleted
                                      ? Colors.white
                                      : AppTheme.muted,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      stages[stepIndex],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 8.5,
                        height: 1.15,
                        fontWeight: isCurrent
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isCurrent
                            ? AppTheme.orangeLight
                            : (isCompleted ? Colors.white70 : AppTheme.muted),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    String label = status.replaceAll('_', ' ').toUpperCase();
    switch (status.toLowerCase()) {
      case 'pending_payment':
        color = AppTheme.yellow;
        break;
      case 'awaiting_approval':
      case 'awaiting_payment_verification':
        color = Colors.amber;
        label = 'AWAITING APPROVAL';
        break;
      case 'confirmed':
        color = AppTheme.green;
        break;
      case 'active':
      case 'ongoing':
        color = AppTheme.orange;
        label = 'ACTIVE';
        break;
      case 'completed':
        color = Colors.teal;
        break;
      case 'cancelled':
      case 'rejected':
        color = AppTheme.red;
        break;
      default:
        color = AppTheme.muted;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildVehicleImage(String url) {
    if (url.isEmpty) {
      return Container(
        color: AppTheme.darkBg,
        child: const Icon(
          Icons.directions_car,
          color: AppTheme.muted,
          size: 48,
        ),
      );
    }
    if (url.startsWith('data:image')) {
      try {
        final base64String = url.split(',').last;
        return Image.memory(
          base64Decode(base64String),
          fit: BoxFit.cover,
          errorBuilder: (c, e, s) => _buildPlaceholder(),
        );
      } catch (_) {
        return _buildPlaceholder();
      }
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (c, e, s) => _buildPlaceholder(),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: AppTheme.darkBg,
      child: const Center(
        child: Icon(Icons.directions_car, color: Colors.white24, size: 48),
      ),
    );
  }
}
