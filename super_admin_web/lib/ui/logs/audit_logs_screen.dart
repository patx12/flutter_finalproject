import 'package:flutter/material.dart';
import 'package:super_admin_web/core/theme/super_admin_theme.dart';

class AuditLogsScreen extends StatelessWidget {
  const AuditLogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SECURITY & COMPLIANCE',
            style: SuperAdminTheme.darkTheme.textTheme.labelSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Global Audit Logs',
            style: SuperAdminTheme.darkTheme.textTheme.headlineLarge,
          ),
          const SizedBox(height: 48),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: SuperAdminTheme.darkCard,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: SuperAdminTheme.line),
              ),
              child: ListView.separated(
                padding: const EdgeInsets.all(24),
                itemCount: 10,
                separatorBuilder: (context, index) =>
                    const Divider(color: SuperAdminTheme.line, height: 32),
                itemBuilder: (context, index) => _buildLogItem(index),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogItem(int index) {
    final actions = [
      'TENANT_PROVISIONED',
      'ADMIN_ACCOUNT_SUSPENDED',
      'PASSWORD_RESET',
      'SYSTEM_UPDATE_DEPLOYED',
    ];
    final action = actions[index % actions.length];

    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: SuperAdminTheme.darkBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.history_toggle_off_rounded,
            color: SuperAdminTheme.muted,
            size: 20,
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                action,
                style: const TextStyle(
                  color: SuperAdminTheme.text,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'By superadmin@orangecrush.com · Target: FastLane Cebu Node',
                style: TextStyle(color: SuperAdminTheme.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        Text(
          'May 22, 00:30',
          style: const TextStyle(color: SuperAdminTheme.muted, fontSize: 11),
        ),
      ],
    );
  }
}
