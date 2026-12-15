import 'package:flutter/material.dart';
import 'package:admin_web/core/services/firestore_service.dart';
import 'package:admin_web/core/theme/admin_theme.dart';
import 'package:admin_web/ui/returns/return_dialog.dart';

class ReturnsScreen extends StatefulWidget {
  const ReturnsScreen({super.key});

  @override
  State<ReturnsScreen> createState() => _ReturnsScreenState();
}

class _ReturnsScreenState extends State<ReturnsScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'ACTIVE RENTALS & RETURNS',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const Text(
          'Process incoming vehicles, check for damages, and update odometer.',
          style: TextStyle(color: AdminTheme.muted, fontSize: 13),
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
                // WB-ADMIN003: the car is out only after pickup has moved the
                // booking to "active". Legacy aliases remain processable.
                final activeRentals = allBookings.where((b) {
                  final status = b['status']?.toString().toLowerCase() ?? '';
                  return status == 'active' ||
                      status == 'ready_for_release' ||
                      status == 'ongoing' ||
                      status == 'rented';
                }).toList();

                if (activeRentals.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.assignment_turned_in_outlined,
                          size: 64,
                          color: AdminTheme.muted,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No vehicles are currently out on rental.',
                          style: TextStyle(color: AdminTheme.muted),
                        ),
                      ],
                    ),
                  );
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
                          dataRowMaxHeight: 75,
                          columns: const [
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
                                'CUSTOMER',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'PICKUP',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'DUE RETURN',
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
                                'ACTION',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                          rows: activeRentals
                              .map(
                                (b) => DataRow(
                                  cells: [
                                    DataCell(
                                      Text(
                                        b['vehicleName'] ?? 'Unknown Vehicle',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        b['customerName'] ?? 'Unknown Customer',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        b['pickupDate'] ?? 'N/A',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        b['returnDate'] ?? 'N/A',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AdminTheme.orangeLight,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      _buildStatusChip(b['status'] ?? 'active'),
                                    ),
                                    DataCell(
                                      ElevatedButton.icon(
                                        onPressed: () => _openReturnDialog(b),
                                        icon: const Icon(
                                          Icons.assignment_return,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'PROCESS RETURN',
                                          style: TextStyle(fontSize: 11),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AdminTheme.orange,
                                          foregroundColor: Colors.white,
                                        ),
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

  void _openReturnDialog(Map<String, dynamic> booking) {
    showDialog(
      context: context,
      builder: (context) => ReturnDialog(booking: booking),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color = Colors.orange;
    if (status == 'active' || status == 'ready_for_release') {
      color = Colors.green;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
