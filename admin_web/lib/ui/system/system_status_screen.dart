import 'package:flutter/material.dart';
import 'package:admin_web/core/theme/admin_theme.dart';

class SystemStatusScreen extends StatelessWidget {
  const SystemStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'INFRASTRUCTURE',
            style: AdminTheme.darkTheme.textTheme.titleMedium?.copyWith(
              fontSize: 12,
              color: AdminTheme.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'System Node Status',
            style: AdminTheme.darkTheme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 48),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = constraints.maxWidth >= 1100
                    ? 3
                    : (constraints.maxWidth >= 640 ? 2 : 1);
                return GridView(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 24,
                    mainAxisSpacing: 24,
                    mainAxisExtent: 170,
                  ),
                  children: [
                    _buildNodeCard(
                      'Firebase Auth',
                      'High Availability',
                      'Healthy',
                      AdminTheme.green,
                    ),
                    _buildNodeCard(
                      'Cloud Firestore',
                      'US-Central Cluster',
                      'Healthy',
                      AdminTheme.green,
                    ),
                    _buildNodeCard(
                      'Storage Buckets',
                      'Regional S3',
                      'Healthy',
                      AdminTheme.green,
                    ),
                    _buildNodeCard(
                      'Notification Service',
                      'FCM Gateway',
                      'Healthy',
                      AdminTheme.green,
                    ),
                    _buildNodeCard(
                      'Email Relay',
                      'SendGrid Node',
                      'Degraded',
                      Colors.orange,
                    ),
                    _buildNodeCard(
                      'Audit Worker',
                      'Serverless Task',
                      'Healthy',
                      AdminTheme.green,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNodeCard(
    String name,
    String detail,
    String status,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AdminTheme.darkCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Text(
                status.toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            name,
            style: const TextStyle(
              color: AdminTheme.text,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            style: const TextStyle(color: AdminTheme.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
