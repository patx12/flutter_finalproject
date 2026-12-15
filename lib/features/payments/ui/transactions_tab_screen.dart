import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/main_navigation_screen.dart';

class TransactionsTabScreen extends StatefulWidget {
  const TransactionsTabScreen({super.key});

  @override
  State<TransactionsTabScreen> createState() => _TransactionsTabScreenState();
}

class _TransactionsTabScreenState extends State<TransactionsTabScreen>
    with SingleTickerProviderStateMixin {
  final FirestoreService _firestoreService = FirestoreService();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text(
          'My Financials',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.5),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.orange,
          labelColor: AppTheme.orange,
          unselectedLabelColor: AppTheme.muted,
          indicatorWeight: 3,
          dividerColor: AppTheme.line,
          tabs: const [
            Tab(text: 'PENDING'),
            Tab(text: 'PAID'),
            Tab(text: 'HISTORY'),
          ],
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _firestoreService.getTransactionsStream(sessionUser.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.orange),
            );
          }

          final allTransactions = snapshot.data ?? [];

          return TabBarView(
            controller: _tabController,
            children: [
              _buildTransactionList(
                allTransactions
                    .where(
                      (tx) =>
                          tx['status'] == 'unpaid' ||
                          tx['status'] == 'pending' ||
                          tx['status'] == 'awaiting_payment_verification',
                    )
                    .toList(),
                'No pending payments found.',
              ),
              _buildTransactionList(
                allTransactions
                    .where(
                      (tx) =>
                          tx['status'] == 'verified' ||
                          tx['status'] == 'approved',
                    )
                    .toList(),
                'No verified payments found.',
              ),
              _buildTransactionList(
                allTransactions,
                'No transaction history found.',
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTransactionList(
    List<Map<String, dynamic>> transactions,
    String emptyMsg,
  ) {
    if (transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              size: 48,
              color: AppTheme.line,
            ),
            const SizedBox(height: 16),
            Text(
              emptyMsg,
              style: const TextStyle(color: AppTheme.muted, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      itemCount: transactions.length,
      itemBuilder: (context, index) {
        final tx = transactions[index];
        final double amount = (tx['amount'] ?? 0.0).toDouble();
        final bool isUnpaid = tx['status'] == 'unpaid';
        final bookingId = (tx['booking_id'] ?? '').toString().toUpperCase();
        final idLabel = bookingId.isEmpty
            ? 'N/A'
            : (bookingId.length >= 8 ? bookingId.substring(0, 8) : bookingId);

        return InkWell(
          onTap: () {
            context
                .findAncestorStateOfType<MainNavigationScreenState>()
                ?.setIndex(2);
          },
          borderRadius: BorderRadius.circular(16),
          child: Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 12),
            color: isUnpaid
                ? AppTheme.orange.withValues(alpha: 0.04)
                : AppTheme.dark.withValues(alpha: 0.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: isUnpaid
                    ? AppTheme.orange.withValues(alpha: 0.3)
                    : AppTheme.line,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 14,
                              color: isUnpaid
                                  ? AppTheme.orange
                                  : AppTheme.muted,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                tx['date'] ?? '',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  color: isUnpaid
                                      ? AppTheme.orangeLight
                                      : AppTheme.muted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildTxStatusBadge(tx['status'] ?? 'pending'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: _buildSmartImage(
                          tx['vehicle_image_url'] ?? '',
                          width: 70,
                          height: 50,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tx['vehicle_name'] ?? 'Car Rental',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'ID: $idLabel',
                              style: const TextStyle(
                                color: AppTheme.textDim,
                                fontSize: 10,
                                letterSpacing: 0.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₱${amount.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: isUnpaid ? AppTheme.orange : AppTheme.text,
                            ),
                          ),
                          Text(
                            isUnpaid ? 'DUE NOW' : 'PROCESSED',
                            style: TextStyle(
                              color: isUnpaid
                                  ? AppTheme.orangeLight
                                  : AppTheme.textDim,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (!isUnpaid) ...[
                    const Divider(height: 24, color: AppTheme.line),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Reference / Method',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppTheme.textDim,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${tx['reference'] ?? 'N/A'} (${tx['method'] ?? 'N/A'})',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.text,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTxStatusBadge(String status) {
    Color bg;
    Color fg;
    String label = status.toUpperCase();

    switch (status.toLowerCase()) {
      case 'verified':
      case 'approved':
        bg = AppTheme.green.withValues(alpha: 0.1);
        fg = AppTheme.green;
        label = 'VERIFIED';
        break;
      case 'pending':
      case 'awaiting_payment_verification':
        bg = AppTheme.yellow.withValues(alpha: 0.1);
        fg = AppTheme.yellow;
        label = 'AUDITING';
        break;
      case 'unpaid':
        bg = AppTheme.orange.withValues(alpha: 0.1);
        fg = AppTheme.orange;
        label = 'UNPAID';
        break;
      case 'rejected':
        bg = AppTheme.red.withValues(alpha: 0.1);
        fg = AppTheme.red;
        break;
      default:
        bg = AppTheme.line;
        fg = AppTheme.text;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.bold,
          fontSize: 8,
          letterSpacing: 0.5,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildSmartImage(String url, {double height = 50, double width = 70}) {
    if (url.isEmpty) {
      return Container(
        color: AppTheme.darkCard,
        height: height,
        width: width,
        child: const Icon(
          Icons.directions_car,
          color: AppTheme.muted,
          size: 20,
        ),
      );
    }
    if (url.startsWith('data:image')) {
      try {
        final base64Part = url.contains(',') ? url.split(',').last : url;
        return Image.memory(
          base64Decode(base64Part),
          height: height,
          width: width,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            color: AppTheme.darkCard,
            height: height,
            width: width,
            child: const Icon(
              Icons.broken_image_outlined,
              color: AppTheme.muted,
              size: 20,
            ),
          ),
        );
      } catch (_) {
        return Container(
          color: AppTheme.darkCard,
          height: height,
          width: width,
          child: const Icon(
            Icons.broken_image_outlined,
            color: AppTheme.muted,
            size: 20,
          ),
        );
      }
    }
    return Image.network(
      url,
      height: height,
      width: width,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        color: AppTheme.darkCard,
        height: height,
        width: width,
        child: const Icon(
          Icons.broken_image_outlined,
          color: AppTheme.muted,
          size: 20,
        ),
      ),
    );
  }
}
