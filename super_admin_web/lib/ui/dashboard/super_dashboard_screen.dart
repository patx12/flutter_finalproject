import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:super_admin_web/core/services/super_firestore_service.dart';
import 'package:super_admin_web/core/theme/super_admin_theme.dart';

class SuperDashboardScreen extends StatelessWidget {
  SuperDashboardScreen({super.key});

  final SuperFirestoreService _service = SuperFirestoreService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _service.getBookingStream(),
      builder: (context, bookingSnap) {
        return StreamBuilder<List<Map<String, dynamic>>>(
          stream: _service.getVehicleStream(),
          builder: (context, vehicleSnap) {
            return StreamBuilder<List<Map<String, dynamic>>>(
              stream: _service.getUserStream(),
              builder: (context, userSnap) {
                if (bookingSnap.hasError ||
                    vehicleSnap.hasError ||
                    userSnap.hasError) {
                  final error =
                      bookingSnap.error ?? vehicleSnap.error ?? userSnap.error;
                  return _buildErrorState('$error');
                }

                return _buildDashboard(
                  context,
                  bookingSnap.data ?? [],
                  vehicleSnap.data ?? [],
                  userSnap.data ?? [],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 64,
              color: SuperAdminTheme.red,
            ),
            const SizedBox(height: 16),
            const Text(
              'Could not load dashboard data',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: SuperAdminTheme.muted,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    List<Map<String, dynamic>> bookings,
    List<Map<String, dynamic>> vehicles,
    List<Map<String, dynamic>> users,
  ) {
    final totalRevenue = bookings.fold(0.0, (runningTotal, booking) {
      final status = booking['status']?.toString().toLowerCase();
      if (status == 'confirmed' ||
          status == 'active' ||
          status == 'ongoing' ||
          status == 'completed') {
        return runningTotal + (booking['totalAmount'] ?? 0.0).toDouble();
      }
      return runningTotal;
    });

    final activeBookings = bookings.where((booking) {
      final status = booking['status']?.toString().toLowerCase();
      return status == 'active' || status == 'ongoing' || status == 'confirmed';
    }).length;

    final pendingKyc = users
        .where((user) => user['kycStatus']?.toString() == 'pending')
        .length;
    final pendingPayments = bookings.where((booking) {
      final status = booking['status']?.toString().toLowerCase();
      return status == 'awaiting_approval' ||
          status == 'awaiting_payment_verification';
    }).length;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 900;
              return GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isNarrow ? 2 : 4,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  mainAxisExtent: 116,
                ),
                children: [
                  _buildMetricCard(
                    title: 'Total Revenue',
                    value: '₱${NumberFormat('#,##0').format(totalRevenue)}',
                  ),
                  _buildMetricCard(
                    title: 'Total Vehicles',
                    value: '${vehicles.length}',
                  ),
                  _buildMetricCard(
                    title: 'Active Bookings',
                    value: '$activeBookings',
                  ),
                  _buildMetricCard(
                    title: 'Pending Verification',
                    value: '${pendingKyc + pendingPayments}',
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 800;
              if (isNarrow) {
                return Column(
                  children: [
                    _buildCardContainer(
                      'Revenue Chart',
                      _buildRevenueChart(bookings),
                    ),
                    const SizedBox(height: 16),
                    _buildCardContainer(
                      'Booking Status',
                      _buildBookingStatusChart(bookings),
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(
                    flex: 6,
                    child: _buildCardContainer(
                      'Revenue Chart',
                      _buildRevenueChart(bookings),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 4,
                    child: _buildCardContainer(
                      'Booking Status',
                      _buildBookingStatusChart(bookings),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Recent Bookings',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${bookings.length} reservations',
                style: const TextStyle(
                  color: SuperAdminTheme.muted,
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildRecentBookingsTable(context, bookings),
        ],
      ),
    );
  }

  Widget _buildMetricCard({required String title, required String value}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: SuperAdminTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SuperAdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: SuperAdminTheme.muted,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildCardContainer(String title, Widget child) {
    return Container(
      height: 280,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: SuperAdminTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SuperAdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _buildRevenueChart(List<Map<String, dynamic>> bookings) {
    final now = DateTime.now();
    final monthly = List.generate(6, (index) {
      final date = DateTime(now.year, now.month - (5 - index));
      return {
        'date': date,
        'label': DateFormat('MMM').format(date),
        'value': 0.0,
      };
    });

    for (final booking in bookings) {
      final status = booking['status']?.toString().toLowerCase();
      if (status != 'confirmed' &&
          status != 'active' &&
          status != 'ongoing' &&
          status != 'completed') {
        continue;
      }

      final date = _bookingDate(booking);
      final index = monthly.indexWhere(
        (month) =>
            (month['date'] as DateTime).year == date.year &&
            (month['date'] as DateTime).month == date.month,
      );
      if (index == -1) continue;

      final amount = (booking['totalAmount'] ?? booking['paidAmount'] ?? 0)
          .toDouble();
      monthly[index]['value'] = (monthly[index]['value'] as double) + amount;
    }

    final values = monthly.map((month) => month['value'] as double).toList();

    return Column(
      children: [
        Expanded(
          child: CustomPaint(
            painter: _RevenueChartPainter(values: values),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: monthly
              .map(
                (month) => Text(
                  month['label'] as String,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  DateTime _bookingDate(Map<String, dynamic> booking) {
    final timestamp = booking['timestamp'];
    if (timestamp is Timestamp) return timestamp.toDate();
    final raw = timestamp?.toString() ?? booking['pickupDate']?.toString();
    if (raw != null && raw.isNotEmpty) {
      return DateTime.tryParse(raw) ?? DateTime.now();
    }
    return DateTime.now();
  }

  Widget _buildBookingStatusChart(List<Map<String, dynamic>> bookings) {
    String statusOf(Map<String, dynamic> booking) =>
        booking['status']?.toString().toLowerCase() ?? '';

    final segments = <_StatusSegment>[
      _StatusSegment(
        label: 'Pending',
        value: bookings.where((booking) {
          final status = statusOf(booking);
          return status == 'pending_payment' ||
              status == 'awaiting_approval' ||
              status == 'awaiting_payment_verification' ||
              status == 'pending';
        }).length,
        color: Colors.amber,
      ),
      _StatusSegment(
        label: 'Confirmed',
        value: bookings
            .where((booking) => statusOf(booking) == 'confirmed')
            .length,
        color: Colors.blue,
      ),
      _StatusSegment(
        label: 'Active',
        value: bookings.where((booking) {
          final status = statusOf(booking);
          return status == 'active' ||
              status == 'ongoing' ||
              status == 'rented' ||
              status == 'ready_for_release';
        }).length,
        color: SuperAdminTheme.primary,
      ),
      _StatusSegment(
        label: 'Completed',
        value: bookings
            .where((booking) => statusOf(booking) == 'completed')
            .length,
        color: Colors.teal,
      ),
      _StatusSegment(
        label: 'Cancelled',
        value: bookings.where((booking) {
          final status = statusOf(booking);
          return status == 'cancelled' || status == 'rejected';
        }).length,
        color: SuperAdminTheme.red,
      ),
    ];
    final total = segments.fold<int>(
      0,
      (runningTotal, segment) => runningTotal + segment.value,
    );

    return Column(
      children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: _BookingStatusPainter(segments: segments),
                  ),
                  if (total == 0)
                    const Center(
                      child: Text(
                        'No data',
                        style: TextStyle(
                          color: SuperAdminTheme.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: segments
              .map(
                (segment) => _buildLegend(
                  segment.color,
                  '${segment.label} (${segment.value})',
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildLegend(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ],
    );
  }

  Widget _buildRecentBookingsTable(
    BuildContext context,
    List<Map<String, dynamic>> bookings,
  ) {
    if (bookings.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: SuperAdminTheme.darkCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: SuperAdminTheme.line),
        ),
        child: const Center(
          child: Text(
            'No bookings recorded yet.',
            style: TextStyle(color: SuperAdminTheme.muted),
          ),
        ),
      );
    }

    final displayList = bookings.take(10).toList();

    return Container(
      decoration: BoxDecoration(
        color: SuperAdminTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SuperAdminTheme.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: constraints.hasBoundedWidth ? constraints.maxWidth : 0,
            ),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(Colors.black26),
              columns: const [
                DataColumn(
                  label: Text(
                    'Booking ID',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Customer',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Vehicle',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Status',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Amount',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Actions',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
              rows: displayList.map((booking) {
                final id = booking['id']?.toString() ?? '';
                final shortId = id.length > 6
                    ? id.substring(0, 6).toUpperCase()
                    : id.toUpperCase();
                final customer =
                    booking['customerName']?.toString() ?? 'Customer';
                final vehicle = booking['vehicleName']?.toString() ?? 'Vehicle';
                final status = booking['status']?.toString() ?? 'pending';
                final amount = (booking['totalAmount'] ?? 0.0).toDouble();

                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        '#$shortId',
                        style: const TextStyle(
                          color: SuperAdminTheme.accent,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        customer,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    DataCell(Text(vehicle)),
                    DataCell(_buildStatusChip(status)),
                    DataCell(
                      Text(
                        '₱${amount.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    DataCell(
                      ElevatedButton(
                        onPressed: () => _showBookingDetails(context, booking),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SuperAdminTheme.darkBg,
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: SuperAdminTheme.line),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'View',
                          style: TextStyle(fontSize: 11),
                        ),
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
  }

  void _showBookingDetails(BuildContext context, Map<String, dynamic> booking) {
    final id = booking['id']?.toString() ?? '';
    final shortId = id.length > 8 ? id.substring(0, 8).toUpperCase() : id;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: SuperAdminTheme.darkCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: SuperAdminTheme.line),
        ),
        title: Text(
          'Booking #$shortId',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow(
              'Customer',
              booking['customerName']?.toString() ?? 'N/A',
            ),
            _buildDetailRow(
              'Vehicle',
              booking['vehicleName']?.toString() ?? 'N/A',
            ),
            _buildDetailRow(
              'Pickup',
              booking['pickupDate']?.toString() ?? 'N/A',
            ),
            _buildDetailRow(
              'Return',
              booking['returnDate']?.toString() ?? 'N/A',
            ),
            _buildDetailRow('Status', booking['status']?.toString() ?? 'N/A'),
            _buildDetailRow(
              'Amount',
              '₱${(booking['totalAmount'] ?? 0.0).toDouble().toStringAsFixed(2)}',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style: TextStyle(color: SuperAdminTheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(
                color: SuperAdminTheme.muted,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: SuperAdminTheme.text,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'confirmed':
        color = Colors.blue;
        break;
      case 'active':
      case 'ongoing':
      case 'rented':
        color = SuperAdminTheme.primary;
        break;
      case 'completed':
        color = Colors.teal;
        break;
      case 'awaiting_approval':
      case 'awaiting_payment_verification':
        color = Colors.amber;
        break;
      case 'cancelled':
      case 'rejected':
        color = SuperAdminTheme.red;
        break;
      default:
        color = SuperAdminTheme.muted;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        status.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _StatusSegment {
  final String label;
  final int value;
  final Color color;

  const _StatusSegment({
    required this.label,
    required this.value,
    required this.color,
  });
}

class _RevenueChartPainter extends CustomPainter {
  final List<double> values;

  _RevenueChartPainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    const left = 10.0;
    const right = 4.0;
    const top = 8.0;
    const bottom = 4.0;
    final chart = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );

    final gridPaint = Paint()
      ..color = SuperAdminTheme.line.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = chart.top + (chart.height * i / 4);
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
    }

    final axisPaint = Paint()
      ..color = SuperAdminTheme.line
      ..strokeWidth = 1.4;
    canvas.drawLine(
      Offset(chart.left, chart.top),
      Offset(chart.left, chart.bottom),
      axisPaint,
    );
    canvas.drawLine(
      Offset(chart.left, chart.bottom),
      Offset(chart.right, chart.bottom),
      axisPaint,
    );

    if (values.isEmpty) return;

    final peak = values.reduce((a, b) => a > b ? a : b);
    final maxValue = peak <= 0 ? 1.0 : peak * 1.15;

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? chart.center.dx
          : chart.left + (chart.width * i / (values.length - 1));
      final normalized = values[i] <= 0 ? 0.0 : values[i] / maxValue;
      final y = chart.bottom - (chart.height * normalized);
      points.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, chart.bottom)
      ..lineTo(points.first.dx, chart.bottom)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          SuperAdminTheme.primary.withValues(alpha: 0.28),
          SuperAdminTheme.primary.withValues(alpha: 0.02),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(chart);
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = SuperAdminTheme.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    final dotPaint = Paint()..color = SuperAdminTheme.accent;
    for (final point in points) {
      canvas.drawCircle(point, 3, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RevenueChartPainter oldDelegate) {
    return oldDelegate.values != values;
  }
}

class _BookingStatusPainter extends CustomPainter {
  final List<_StatusSegment> segments;

  _BookingStatusPainter({required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 2;
    if (radius <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final total = segments.fold<int>(
      0,
      (runningTotal, segment) => runningTotal + segment.value,
    );

    if (total <= 0) {
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = SuperAdminTheme.darkBg,
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = SuperAdminTheme.line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      return;
    }

    var start = -math.pi / 2;
    final boundaries = <double>[];
    for (final segment in segments) {
      if (segment.value <= 0) continue;
      final sweep = 2 * math.pi * segment.value / total;
      canvas.drawArc(
        rect,
        start,
        sweep,
        true,
        Paint()
          ..color = segment.color
          ..style = PaintingStyle.fill,
      );
      start += sweep;
      boundaries.add(start);
    }

    final separatorPaint = Paint()
      ..color = SuperAdminTheme.darkCard
      ..strokeWidth = 2;
    for (final boundary in boundaries) {
      canvas.drawLine(
        center,
        Offset(
          center.dx + radius * math.cos(boundary),
          center.dy + radius * math.sin(boundary),
        ),
        separatorPaint,
      );
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = SuperAdminTheme.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _BookingStatusPainter oldDelegate) {
    return oldDelegate.segments != segments;
  }
}
