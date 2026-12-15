import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:admin_web/core/services/firestore_service.dart';
import 'package:admin_web/core/theme/admin_theme.dart';
import 'package:admin_web/ui/bookings/booking_detail_dialog.dart';

class PaymentsAuditScreen extends StatefulWidget {
  const PaymentsAuditScreen({super.key});

  @override
  State<PaymentsAuditScreen> createState() => _PaymentsAuditScreenState();
}

class _PaymentsAuditScreenState extends State<PaymentsAuditScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  String _selectedFilter = 'Pending';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PAYMENT VERIFICATION QUEUE',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Review and verify manual GCash transactions from customers.',
                  style: TextStyle(color: AdminTheme.muted),
                ),
              ],
            ),
            _buildFilterTabs(),
          ],
        ),
        const SizedBox(height: 32),

        Expanded(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AdminTheme.darkCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminTheme.line),
            ),
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _firestoreService.getBookingStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AdminTheme.orange),
                  );
                }

                final allBookings = snapshot.data ?? [];

                // Filter logic
                final filtered = allBookings.where((b) {
                  final status = b['status']?.toString() ?? '';
                  if (_selectedFilter == 'Pending') {
                    return status == 'awaiting_approval' ||
                        status == 'awaiting_payment_verification' ||
                        status == 'pending';
                  }
                  if (_selectedFilter == 'Verified') {
                    return status == 'confirmed' ||
                        status == 'active' ||
                        status == 'ready_for_release' ||
                        status == 'ongoing' ||
                        status == 'rented' ||
                        status == 'completed';
                  }
                  return true; // 'All'
                }).toList();

                if (filtered.isEmpty) {
                  return _buildEmptyState();
                }

                return LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: constraints.hasBoundedWidth
                              ? constraints.maxWidth
                              : 0,
                        ),
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(
                            AdminTheme.darkBg.withValues(alpha: 0.5),
                          ),
                          dataRowMaxHeight: 100,
                          columns: const [
                            DataColumn(
                              label: Text(
                                'DATE',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'CUSTOMER',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'RECEIPT',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'AMOUNT & REF',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'STATUS',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'ACTIONS',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                          rows: filtered.map((b) {
                            final payments = b['payments'] as List?;
                            final latest =
                                (payments != null && payments.isNotEmpty)
                                ? payments.last
                                : {};
                            final receiptUrl =
                                latest['receiptUrl'] ?? b['receiptUrl'];

                            return DataRow(
                              cells: [
                                DataCell(
                                  Text(
                                    latest['date'] ?? b['pickupDate'] ?? 'N/A',
                                  ),
                                ),
                                DataCell(
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        b['customerName'] ?? 'Unknown',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '#${(b['id']?.toString() ?? '').length > 6 ? b['id']?.toString().substring(0, 6) : b['id']}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AdminTheme.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                DataCell(
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: _buildReceiptThumbnail(receiptUrl),
                                  ),
                                ),
                                DataCell(
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '₱${latest['amount'] ?? b['totalAmount']}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AdminTheme.orangeLight,
                                        ),
                                      ),
                                      Text(
                                        latest['reference'] ?? 'NO REF',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AdminTheme.muted,
                                          fontFamily: 'monospace',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                DataCell(
                                  _buildStatusChip(b['status'] ?? 'pending'),
                                ),
                                DataCell(
                                  Row(
                                    children: [
                                      ElevatedButton(
                                        onPressed: () => _viewDetails(b),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              (b['status'] ==
                                                      'awaiting_approval' ||
                                                  b['status'] ==
                                                      'awaiting_payment_verification')
                                              ? AdminTheme.orange
                                              : AdminTheme.darkBg,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                          ),
                                          side: BorderSide(
                                            color:
                                                (b['status'] ==
                                                        'awaiting_approval' ||
                                                    b['status'] ==
                                                        'awaiting_payment_verification')
                                                ? Colors.transparent
                                                : AdminTheme.line,
                                          ),
                                        ),
                                        child: Text(
                                          (b['status'] == 'awaiting_approval' ||
                                                  b['status'] ==
                                                      'awaiting_payment_verification')
                                              ? 'VERIFY'
                                              : 'DETAILS',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReceiptThumbnail(dynamic url) {
    if (url == null || url.toString().isEmpty) {
      return Container(
        width: 60,
        height: 80,
        decoration: BoxDecoration(
          color: AdminTheme.darkBg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          Icons.no_photography_outlined,
          size: 20,
          color: AdminTheme.muted,
        ),
      );
    }
    return GestureDetector(
      onTap: () => _showFullReceipt(url.toString()),
      child: Tooltip(
        message: 'Click to enlarge',
        child: Container(
          width: 64,
          height: 80,
          decoration: BoxDecoration(
            color: AdminTheme.darkBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminTheme.line, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: url.toString().startsWith('data:image')
              ? Image.memory(
                  base64Decode(url.toString().split(',').last),
                  fit: BoxFit.cover,
                )
              : Image.network(
                  url.toString(),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.broken_image, size: 20),
                ),
        ),
      ),
    );
  }

  void _showFullReceipt(String url) {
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

  Widget _buildFilterTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AdminTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminTheme.line),
      ),
      child: Row(
        children: ['Pending', 'Verified', 'All'].map((f) {
          final isSelected = _selectedFilter == f;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = f),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AdminTheme.orange : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                f,
                style: TextStyle(
                  color: isSelected ? Colors.white : AdminTheme.muted,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 13,
                ),
              ),
            ),
          );
        }).toList(),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        status.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _viewDetails(Map<String, dynamic> booking) {
    showDialog(
      context: context,
      builder: (context) => BookingDetailDialog(booking: booking),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.verified_user_outlined, size: 64, color: AdminTheme.muted),
          SizedBox(height: 16),
          Text(
            'All payments are verified. Queue empty!',
            style: TextStyle(color: AdminTheme.muted),
          ),
        ],
      ),
    );
  }
}
