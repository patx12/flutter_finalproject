import 'package:flutter/material.dart';
import 'package:super_admin_web/core/theme/super_admin_theme.dart';
import 'package:super_admin_web/core/services/super_firestore_service.dart';

class TenantManagementScreen extends StatefulWidget {
  const TenantManagementScreen({super.key});

  @override
  State<TenantManagementScreen> createState() => _TenantManagementScreenState();
}

class _TenantManagementScreenState extends State<TenantManagementScreen> {
  final SuperFirestoreService _service = SuperFirestoreService();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ACCESS CONTROL',
                    style: SuperAdminTheme.darkTheme.textTheme.labelSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Admin & Tenant Management',
                    style: SuperAdminTheme.darkTheme.textTheme.headlineLarge,
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showAddAdminDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('PROVISION NEW TENANT'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SuperAdminTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: SuperAdminTheme.darkCard,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: SuperAdminTheme.line),
              ),
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _service.getAdminTenantsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final admins = snapshot.data ?? [];
                  if (admins.isEmpty) {
                    return const Center(
                      child: Text(
                        'No admin accounts found in the system.',
                        style: TextStyle(color: SuperAdminTheme.muted),
                      ),
                    );
                  }

                  return ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: LayoutBuilder(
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
                                SuperAdminTheme.darkBg.withValues(alpha: 0.5),
                              ),
                              dataRowMaxHeight: 80,
                              columns: const [
                                DataColumn(
                                  label: Text('ADMIN / TENANT IDENTITY'),
                                ),
                                DataColumn(label: Text('STATUS')),
                                DataColumn(label: Text('CREATED')),
                                DataColumn(label: Text('TENANT ID')),
                                DataColumn(label: Text('ACTIONS')),
                              ],
                              rows: admins.map((admin) {
                                final name =
                                    '${admin['firstName'] ?? ''} ${admin['lastName'] ?? 'Admin'}';
                                final email = admin['email'] ?? 'N/A';
                                final status = admin['status'] ?? 'active';
                                final String id = admin['id'] ?? 'N/A';

                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: SuperAdminTheme
                                                .primary
                                                .withValues(alpha: 0.1),
                                            child: Text(
                                              name.isNotEmpty ? name[0] : 'A',
                                              style: const TextStyle(
                                                color: SuperAdminTheme.primary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                name,
                                                style: const TextStyle(
                                                  color: SuperAdminTheme.text,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(
                                                email,
                                                style: const TextStyle(
                                                  color: SuperAdminTheme.muted,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    DataCell(_buildStatusChip(status)),
                                    DataCell(
                                      Text(
                                        admin['createdAt'] != null
                                            ? 'Active Member'
                                            : 'Legacy',
                                        style: const TextStyle(
                                          color: SuperAdminTheme.text,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        id.length > 8
                                            ? id.substring(0, 8).toUpperCase()
                                            : id,
                                        style: const TextStyle(
                                          color: SuperAdminTheme.muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Row(
                                        children: [
                                          _buildActionButton(
                                            status == 'active'
                                                ? Icons.pause_circle_outline
                                                : Icons.play_circle_outline,
                                            status == 'active'
                                                ? 'Suspend'
                                                : 'Unsuspend',
                                            status == 'active'
                                                ? Colors.orange
                                                : Colors.green,
                                            () => _service.updateAdminStatus(
                                              id,
                                              status == 'active',
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          _buildActionButton(
                                            Icons.delete_outline,
                                            'Purge',
                                            SuperAdminTheme.red,
                                            () => _service.purgeAdminNode(id),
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
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color = status == 'active'
        ? SuperAdminTheme.green
        : SuperAdminTheme.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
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

  Widget _buildActionButton(
    IconData icon,
    String tooltip,
    Color color,
    VoidCallback onPressed,
  ) {
    return Tooltip(
      message: tooltip,
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: IconButton(
          onPressed: onPressed,
          icon: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }

  void _showAddAdminDialog(BuildContext context) {
    bool saasAccepted = false;
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: SuperAdminTheme.darkCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: SuperAdminTheme.line),
          ),
          title: const Text(
            'PROVISION NEW TENANT NODE',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: -0.5),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'SYSTEM CONFIGURATION',
                style: TextStyle(
                  fontSize: 10,
                  color: SuperAdminTheme.muted,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Tenant Business Name',
                  hintText: 'e.g. OrangeCrush Manila',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Primary Admin Email',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'System Access Password',
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'LICENSING & PAYMENTS',
                style: TextStyle(
                  fontSize: 10,
                  color: SuperAdminTheme.muted,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SuperAdminTheme.darkBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: SuperAdminTheme.line),
                ),
                child: Column(
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Monthly License Fee',
                          style: TextStyle(
                            color: SuperAdminTheme.text,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          '₱2,499.00',
                          style: TextStyle(
                            color: SuperAdminTheme.accent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Billing Cycle',
                          style: TextStyle(
                            color: SuperAdminTheme.muted,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          'Every 30 Days',
                          style: TextStyle(
                            color: SuperAdminTheme.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Checkbox(
                    value: saasAccepted,
                    onChanged: (v) =>
                        setDialogState(() => saasAccepted = v ?? false),
                    activeColor: SuperAdminTheme.primary,
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _showSaaSTermsDialog(context),
                      child: const Text.rich(
                        TextSpan(
                          text: 'I confirm the ',
                          style: TextStyle(
                            color: SuperAdminTheme.muted,
                            fontSize: 11,
                          ),
                          children: [
                            TextSpan(
                              text:
                                  'Monthly Subscription Agreement & Platform Usage Policy',
                              style: TextStyle(
                                color: SuperAdminTheme.primary,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'CANCEL',
                style: TextStyle(color: SuperAdminTheme.muted),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16.0, bottom: 8.0),
              child: ElevatedButton(
                onPressed: saasAccepted
                    ? () async {
                        if (nameController.text.isEmpty ||
                            emailController.text.isEmpty) {
                          return;
                        }

                        await _service.provisionTenant({
                          'firstName': nameController.text,
                          'email': emailController.text,
                          'password': passController
                              .text, // Note: In production, user creation happens via Auth
                        });

                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                '✅ Tenant provisioned successfully!',
                              ),
                              backgroundColor: SuperAdminTheme.green,
                            ),
                          );
                        }
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: SuperAdminTheme.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('ACTIVATE TENANT'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSaaSTermsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: SuperAdminTheme.darkCard,
        title: const Text(
          'SaaS Subscription & Usage Agreement',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTermsSection(
                  '1. Subscription Model',
                  'The tenant agrees to a recurring monthly fee of ₱2,499.00. Access to the admin dashboard will be automatically suspended if payment is not received within 3 days of the billing date.',
                ),
                _buildTermsSection(
                  '2. Platform Usage',
                  'The system is provided as-is. The tenant is responsible for managing their own vehicle inventory, bookings, and customer data compliance.',
                ),
                _buildTermsSection(
                  '3. Super Admin Authority',
                  'The Super Admin reserves the right to suspend or terminate any tenant node found to be in violation of local car rental regulations or engaging in fraudulent activity.',
                ),
                _buildTermsSection(
                  '4. Data & Privacy',
                  'Tenant data is encrypted and stored securely. Super Admin does not access individual customer PII except for system-wide auditing and security purposes.',
                ),
                _buildTermsSection(
                  '5. Support & Maintenance',
                  'System updates and maintenance are performed by the Super Admin team. Scheduled downtime will be communicated 24 hours in advance.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: SuperAdminTheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: SuperAdminTheme.primary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: const TextStyle(
              color: SuperAdminTheme.text,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
