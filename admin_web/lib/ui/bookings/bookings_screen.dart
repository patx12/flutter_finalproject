import 'package:flutter/material.dart';
import 'package:admin_web/core/services/firestore_service.dart';
import 'package:admin_web/core/theme/admin_theme.dart';
import 'package:admin_web/ui/bookings/booking_detail_dialog.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  String _selectedFilter = 'All';

  void _viewDetails(Map<String, dynamic> booking) {
    showDialog(
      context: context,
      builder: (context) => BookingDetailDialog(booking: booking),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'RESERVATION TRACKING',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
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

                final bookings = snapshot.data ?? [];

                // Firestore data doesn't naturally have an 'id' inside the data map in our map() call in service,
                // but the service map includes doc.id in other files. Let's check getBookingStream again.
                // Wait, getBookingStream currently is: snapshot.docs.map((doc) => doc.data()).toList()
                // I need to add doc.id there too.

                final filtered = _selectedFilter == 'All'
                    ? bookings
                    : bookings.where(_matchesFilter).toList();

                if (filtered.isEmpty) {
                  return _buildEmptyState();
                }

                return LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    scrollDirection: Axis.vertical,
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
                          dataRowMaxHeight: 70,
                          columns: const [
                            DataColumn(
                              label: Text(
                                'BOOKING ID',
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
                                'VEHICLE',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'DATES',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'AMOUNT',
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
                          rows: filtered
                              .map(
                                (b) => DataRow(
                                  cells: [
                                    DataCell(
                                      Text(
                                        '#${b['id']?.toString().substring(0, 6) ?? 'N/A'}',
                                        style: const TextStyle(
                                          color: AdminTheme.muted,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        b['customerName'] ??
                                            b['userId'] ??
                                            'Unknown User',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        b['vehicleName'] ??
                                            b['vehicleId'] ??
                                            'Unknown Car',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        '${b['pickupDate']} - ${b['returnDate']}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        '₱${b['totalAmount']}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AdminTheme.orangeLight,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      _buildStatusChip(
                                        b['status'] ?? 'pending',
                                      ),
                                    ),
                                    DataCell(
                                      Row(
                                        children: [
                                          IconButton(
                                            icon: const Icon(
                                              Icons.remove_red_eye_outlined,
                                              size: 18,
                                            ),
                                            onPressed: () => _viewDetails(b),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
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

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_outlined, size: 64, color: AdminTheme.muted),
          SizedBox(height: 16),
          Text(
            'No reservations match your filter',
            style: TextStyle(color: AdminTheme.muted),
          ),
        ],
      ),
    );
  }

  /// Tab labels are user-facing; map them to the documented booking states.
  bool _matchesFilter(Map<String, dynamic> booking) {
    final status = booking['status']?.toString().toLowerCase() ?? '';
    switch (_selectedFilter) {
      case 'Pending':
        return status == 'pending_payment' ||
            status == 'awaiting_approval' ||
            status == 'awaiting_payment_verification' ||
            status == 'pending';
      case 'Confirmed':
        return status == 'confirmed';
      case 'Ongoing':
        return status == 'active' ||
            status == 'ready_for_release' ||
            status == 'ongoing' ||
            status == 'rented';
      case 'Returned':
        return status == 'completed';
      case 'Cancelled':
        return status == 'cancelled' || status == 'rejected';
      default:
        return true;
    }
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
        color = Colors.green;
        break;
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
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

  Widget _buildFilterTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AdminTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminTheme.line),
      ),
      child: Row(
        children:
            [
              'All',
              'Pending',
              'Confirmed',
              'Ongoing',
              'Returned',
              'Cancelled',
            ].map((f) {
              final isSelected = _selectedFilter == f;
              return GestureDetector(
                onTap: () => setState(() => _selectedFilter = f),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? AdminTheme.orange : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    f,
                    style: TextStyle(
                      color: isSelected ? Colors.white : AdminTheme.muted,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      fontSize: 13,
                    ),
                  ),
                ),
              );
            }).toList(),
      ),
    );
  }
}
