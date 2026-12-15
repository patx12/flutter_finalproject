import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:admin_web/core/theme/admin_theme.dart';
import 'package:admin_web/core/services/firestore_service.dart';
import 'package:admin_web/ui/bookings/pickup_inspection_form.dart';
import 'package:admin_web/ui/inventory/return_inspection_form.dart';

class BookingDetailDialog extends StatelessWidget {
  final Map<String, dynamic> booking;
  const BookingDetailDialog({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final FirestoreService firestoreService = FirestoreService();
    final String status = booking['status'] ?? 'pending';

    return Dialog(
      backgroundColor: AdminTheme.darkBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AdminTheme.line),
      ),
      child: Container(
        width: 600,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        padding: const EdgeInsets.all(32),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BOOKING DETAILS',
                        style: TextStyle(
                          color: AdminTheme.orange,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '#${booking['id']?.toString().toUpperCase() ?? 'NEW'}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  _buildStatusChip(status),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: AdminTheme.muted),
                  ),
                ],
              ),
              const Divider(height: 40, color: AdminTheme.line),

              if (status == 'cancelled' || status == 'rejected')
                _buildCancellationNotice(),

              // Vehicle Photo
              Builder(
                builder: (context) {
                  final vehicleMap =
                      booking['vehicle'] as Map<String, dynamic>?;
                  final imageUrl = vehicleMap?['imageUrl']?.toString() ?? '';
                  if (imageUrl.isNotEmpty) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: imageUrl.startsWith('data:image')
                            ? Image.memory(
                                base64Decode(imageUrl.split(',').last),
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              )
                            : Image.network(
                                imageUrl,
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  height: 180,
                                  color: AdminTheme.darkCard,
                                  child: const Icon(
                                    Icons.directions_car,
                                    color: AdminTheme.muted,
                                    size: 48,
                                  ),
                                ),
                              ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),

              _buildSection('CUSTOMER INFO', [
                _buildInfoRow(
                  Icons.person_outline,
                  'Name',
                  booking['customerName'] ?? 'Unknown',
                ),
                _buildInfoRow(
                  Icons.email_outlined,
                  'User ID',
                  booking['userId'] ?? 'N/A',
                ),
              ]),
              const SizedBox(height: 24),
              _buildSection('VEHICLE INFO', [
                _buildInfoRow(
                  Icons.directions_car_filled_outlined,
                  'Car',
                  booking['vehicleName'] ?? 'Unknown',
                ),
                _buildInfoRow(
                  Icons.calendar_today_outlined,
                  'Duration',
                  '${booking['pickupDate']} to ${booking['returnDate']}',
                ),
              ]),
              const SizedBox(height: 24),

              _buildSection('PAYMENT & FINANCE', [
                _buildInfoRow(
                  Icons.payments_outlined,
                  'Total Amount',
                  '₱${booking['totalAmount']}',
                  isBold: true,
                ),
              ]),

              const SizedBox(height: 32),
              const Text(
                'WORKFLOW CONTROL',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AdminTheme.muted,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 12),

              _buildWorkflowPanel(context, firestoreService, status),

              const SizedBox(height: 32),
              const Text(
                'PAYMENT PROOF (GCASH)',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AdminTheme.muted,
                ),
              ),
              const SizedBox(height: 8),
              _buildPaymentProof(context),

              const SizedBox(height: 32),
              if (status == 'pending' ||
                  status == 'pending_payment' ||
                  status == 'awaiting_approval' ||
                  status == 'awaiting_payment_verification')
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _updateStatus(
                          context,
                          firestoreService,
                          'cancelled',
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          side: const BorderSide(color: AdminTheme.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Reject Payment',
                          style: TextStyle(
                            color: AdminTheme.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _updateStatus(
                          context,
                          firestoreService,
                          'confirmed',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Verify Payment',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCancellationNotice() {
    final cancelledBy = (booking['cancelledBy'] ?? '').toString().toLowerCase();
    final reason = (booking['cancellationReason'] ?? booking['notes'] ?? '')
        .toString()
        .trim();
    final refundStatus = (booking['refundStatus'] ?? '')
        .toString()
        .toLowerCase();

    final label = cancelledBy == 'customer'
        ? 'Cancelled by customer'
        : (cancelledBy == 'admin'
              ? 'Cancelled by admin'
              : 'Cancelled by system');

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminTheme.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminTheme.red.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.cancel_outlined,
                color: AdminTheme.red,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AdminTheme.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              if (refundStatus == 'pending_review')
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AdminTheme.orange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'REFUND REVIEW',
                    style: TextStyle(
                      color: AdminTheme.orangeLight,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
            ],
          ),
          if (reason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              reason,
              style: const TextStyle(
                color: AdminTheme.muted,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status) {
      case 'confirmed':
        color = Colors.blue;
        break;
      case 'active':
        color = Colors.green;
        break;
      case 'ready_for_release':
      case 'ongoing':
      case 'rented':
        color = Colors.orange;
        break;
      case 'completed':
        color = Colors.teal;
        break;
      case 'cancelled':
        color = AdminTheme.red;
        break;
      case 'awaiting_approval':
      case 'awaiting_payment_verification':
        color = Colors.amber;
        break;
      default:
        color = AdminTheme.muted;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        status.toUpperCase().replaceAll('_', ' '),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: AdminTheme.muted,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value, {
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AdminTheme.muted),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(color: AdminTheme.muted, fontSize: 13),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              ),
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkflowPanel(
    BuildContext context,
    FirestoreService service,
    String status,
  ) {
    if (status == 'confirmed') {
      return _buildWorkflowStep(
        title: 'STEP 1: PERFORM PICKUP INSPECTION',
        subtitle: 'Capture current odometer and fuel before handing keys.',
        icon: Icons.fact_check_outlined,
        color: AdminTheme.orange,
        onPressed: () => _openPickupForm(context),
      );
    }

    // WB-ADMIN003: pickup moves the booking to "active". From there the only
    // remaining workflow step is the return inspection. Legacy aliases are
    // accepted so older records can still be completed.
    if (status == 'active' ||
        status == 'ready_for_release' ||
        status == 'ongoing' ||
        status == 'rented') {
      return _buildWorkflowStep(
        title: 'STEP 2: PROCESS RETURN',
        subtitle: 'Final inspection and settlement upon vehicle return.',
        icon: Icons.assignment_return_outlined,
        color: Colors.blueAccent,
        onPressed: () => _openReturnForm(context),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(
        child: Text(
          'No active workflow for this status.',
          style: TextStyle(color: AdminTheme.muted, fontSize: 13),
        ),
      ),
    );
  }

  Widget _buildWorkflowStep({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 12,
        ),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: AdminTheme.muted, fontSize: 11),
        ),
        trailing: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text(
            'GO',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentProof(BuildContext context) {
    final payments = booking['payments'] as List?;
    final latestPayment = (payments != null && payments.isNotEmpty)
        ? payments.last
        : null;
    final receiptUrl = latestPayment?['receiptUrl'] ?? booking['receiptUrl'];

    if (receiptUrl == null) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: AdminTheme.darkCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AdminTheme.line),
        ),
        child: const Center(
          child: Text(
            'No receipt uploaded',
            style: TextStyle(color: AdminTheme.muted, fontSize: 12),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () => _showFullReceipt(context, receiptUrl.toString()),
      child: Stack(
        children: [
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AdminTheme.darkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AdminTheme.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: receiptUrl.toString().startsWith('data:image')
                ? Image.memory(
                    base64Decode(receiptUrl.toString().split(',').last),
                    fit: BoxFit.contain,
                  )
                : Image.network(receiptUrl.toString(), fit: BoxFit.contain),
          ),
          Positioned(
            bottom: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.zoom_in, color: Colors.white, size: 14),
                  SizedBox(width: 4),
                  Text(
                    'CLICK TO ENLARGE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showFullReceipt(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white, size: 32),
              ),
            ),
            Flexible(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: InteractiveViewer(
                  child: url.startsWith('data:image')
                      ? Image.memory(base64Decode(url.split(',').last))
                      : Image.network(url),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _updateStatus(
    BuildContext context,
    FirestoreService service,
    String status,
  ) async {
    final vehicleId =
        booking['vehicleId'] ??
        (booking['vehicle'] is Map ? booking['vehicle']['id'] : null);

    if (status == 'cancelled') {
      final reason = await _showCancellationDialog(context);
      if (reason == null) return; // User aborted

      await service.updateBookingStatus(
        booking['id'],
        status,
        vehicleId: vehicleId?.toString(),
        additionalData: {
          'cancellationReason': reason,
          'cancelledAt': DateTime.now().toIso8601String(),
        },
      );
    } else {
      await service.updateBookingStatus(
        booking['id'],
        status,
        vehicleId: vehicleId?.toString(),
      );
    }

    if (context.mounted) Navigator.pop(context);
  }

  Future<String?> _showCancellationDialog(BuildContext context) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AdminTheme.darkCard,
        title: const Text(
          'Cancel Booking',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Please provide a reason for cancelling this booking. This will be stored with the booking.',
              style: TextStyle(color: AdminTheme.muted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText:
                    'e.g. Invalid payment reference, Receipt unreadable, etc.',
                hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
                filled: true,
                fillColor: AdminTheme.darkBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AdminTheme.muted),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              Navigator.pop(context, controller.text.trim());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminTheme.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _openPickupForm(BuildContext context) {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (context) => PickupInspectionForm(booking: booking),
    );
  }

  void _openReturnForm(BuildContext context) {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (context) => ReturnInspectionForm(booking: booking),
    );
  }
}
