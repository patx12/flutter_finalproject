import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:admin_web/core/theme/admin_theme.dart';
import 'package:intl/intl.dart';

class ActivityLogsScreen extends StatefulWidget {
  const ActivityLogsScreen({super.key});

  @override
  State<ActivityLogsScreen> createState() => _ActivityLogsScreenState();
}

class _ActivityLogsScreenState extends State<ActivityLogsScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'AUDIT LOGS',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 700;
            final searchField = SizedBox(
              width: isNarrow ? double.infinity : 300,
              child: TextField(
                onChanged: (val) =>
                    setState(() => _searchQuery = val.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search logs...',
                  prefixIcon: const Icon(Icons.search, color: AdminTheme.muted),
                  filled: true,
                  fillColor: AdminTheme.darkBg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: AdminTheme.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: AdminTheme.line),
                  ),
                ),
              ),
            );

            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Immutable audit trail of all administrative actions and system events.',
                    style: TextStyle(color: AdminTheme.muted),
                  ),
                  const SizedBox(height: 12),
                  searchField,
                ],
              );
            }

            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Immutable audit trail of all administrative actions and system events.',
                    style: TextStyle(color: AdminTheme.muted),
                  ),
                ),
                const SizedBox(width: 16),
                searchField,
              ],
            );
          },
        ),
        const SizedBox(height: 32),

        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: AdminTheme.darkCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminTheme.line),
            ),
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('audit_logs')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AdminTheme.orange),
                  );
                }

                final allLogs = snapshot.data?.docs ?? [];

                final logs = _searchQuery.isEmpty
                    ? allLogs
                    : allLogs.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final action = (data['action'] ?? '')
                            .toString()
                            .toLowerCase();
                        final admin = (data['adminId'] ?? '')
                            .toString()
                            .toLowerCase();
                        return action.contains(_searchQuery) ||
                            admin.contains(_searchQuery);
                      }).toList();

                if (logs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 64,
                          color: AdminTheme.muted,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No activity logs found.',
                          style: TextStyle(color: AdminTheme.muted),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(24),
                  itemCount: logs.length,
                  separatorBuilder: (context, index) =>
                      const Divider(color: AdminTheme.line, height: 32),
                  itemBuilder: (context, index) {
                    final dynLog = logs[index];
                    final log = dynLog.data() as Map<String, dynamic>;
                    final timestamp = log['timestamp'] as Timestamp?;
                    final dateStr = timestamp != null
                        ? DateFormat(
                            'yyyy-MM-dd HH:mm:ss',
                          ).format(timestamp.toDate())
                        : 'N/A';

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AdminTheme.darkBg,
                            shape: BoxShape.circle,
                            border: Border.all(color: AdminTheme.line),
                          ),
                          child: const Icon(
                            Icons.bolt_rounded,
                            color: AdminTheme.orange,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                log['action'] ?? 'Unknown Action',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.person_outline,
                                    size: 12,
                                    color: AdminTheme.muted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    log['adminId'] ?? 'System',
                                    style: const TextStyle(
                                      color: AdminTheme.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  const Icon(
                                    Icons.access_time,
                                    size: 12,
                                    color: AdminTheme.muted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    dateStr,
                                    style: const TextStyle(
                                      color: AdminTheme.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
