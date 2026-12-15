import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:admin_web/core/services/firestore_service.dart';
import 'package:admin_web/core/theme/admin_theme.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirestoreService _firestoreService = FirestoreService();
  String _customerFilter = 'All';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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
                  'USER MANAGEMENT',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Manage your organization\'s customers and team members.',
                  style: TextStyle(color: AdminTheme.muted, fontSize: 13),
                ),
              ],
            ),
            _buildTabSelector(),
          ],
        ),
        const SizedBox(height: 32),

        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [_buildCustomerList(), _buildStaffList()],
          ),
        ),
      ],
    );
  }

  Widget _buildTabSelector() {
    return SizedBox(
      width: 400,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AdminTheme.darkCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AdminTheme.line),
        ),
        child: TabBar(
          controller: _tabController,
          isScrollable: false,
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: AdminTheme.orange,
            borderRadius: BorderRadius.circular(8),
          ),
          labelColor: Colors.white,
          unselectedLabelColor: AdminTheme.muted,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.normal,
            fontSize: 13,
          ),
          tabs: const [
            Tab(text: 'CUSTOMERS'),
            Tab(text: 'STAFF MEMBERS'),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text(
              'RENTAL CUSTOMERS',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AdminTheme.orangeLight,
              ),
            ),
            const Spacer(),
            _buildCustomerFilterTabs(),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AdminTheme.darkCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminTheme.line),
            ),
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _firestoreService.getUserStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AdminTheme.orange),
                  );
                }

                // Filter for customers (role != 'admin')
                final users = snapshot.data ?? [];
                final customers = users
                    .where((u) => u['role'] != 'admin')
                    .toList();

                final filtered = _customerFilter == 'All'
                    ? customers
                    : customers.where((u) {
                        final status =
                            u['kycStatus']?.toString().toLowerCase() ??
                            'unverified';
                        if (_customerFilter == 'Pending') {
                          return status == 'pending';
                        }
                        if (_customerFilter == 'Verified') {
                          return status == 'verified';
                        }
                        if (_customerFilter == 'Unverified') {
                          return status == 'unverified';
                        }
                        return true;
                      }).toList();

                if (filtered.isEmpty) {
                  return _buildEmptyState('No customers found.');
                }

                return _buildDataTable(filtered, isStaff: false);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStaffList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'ADMINISTRATIVE TEAM',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AdminTheme.orangeLight,
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _showAddStaffDialog(),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('ADD MEMBER'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminTheme.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AdminTheme.darkCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminTheme.line),
            ),
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _firestoreService.getUserStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AdminTheme.orange),
                  );
                }

                final users = snapshot.data ?? [];
                final staff = users
                    .where((u) => u['role'] == 'admin' || u['role'] == 'staff')
                    .toList();

                if (staff.isEmpty) {
                  return _buildEmptyState('No staff members assigned.');
                }

                return _buildDataTable(staff, isStaff: true);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDataTable(
    List<Map<String, dynamic>> users, {
    required bool isStaff,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: constraints.hasBoundedWidth ? constraints.maxWidth : 0,
            ),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(
                AdminTheme.darkBg.withValues(alpha: 0.5),
              ),
              dataRowMaxHeight: 70,
              columns: [
                const DataColumn(
                  label: Text(
                    'NAME',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
                const DataColumn(
                  label: Text(
                    'CONTACT',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
                if (!isStaff)
                  const DataColumn(
                    label: Text(
                      'KYC VERIFICATION',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                if (isStaff)
                  const DataColumn(
                    label: Text(
                      'ROLE',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                const DataColumn(
                  label: Text(
                    'CREATED',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
                const DataColumn(
                  label: Text(
                    'ACTIONS',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
              ],
              rows: users
                  .map(
                    (u) => DataRow(
                      cells: [
                        DataCell(
                          Text(
                            '${u['firstName']} ${u['lastName']}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataCell(
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                u['email'] ?? 'N/A',
                                style: const TextStyle(fontSize: 11),
                              ),
                              Text(
                                u['phone'] ?? 'N/A',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AdminTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isStaff)
                          DataCell(
                            _buildStatusChip(u['kycStatus'] ?? 'unverified'),
                          ),
                        if (isStaff)
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    (u['role'] == 'admin'
                                            ? AdminTheme.orange
                                            : Colors.blue)
                                        .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color:
                                      (u['role'] == 'admin'
                                              ? AdminTheme.orange
                                              : Colors.blue)
                                          .withValues(alpha: 0.5),
                                ),
                              ),
                              child: Text(
                                (u['role']?.toString().toUpperCase() ??
                                    'STAFF'),
                                style: TextStyle(
                                  color: u['role'] == 'admin'
                                      ? AdminTheme.orange
                                      : Colors.blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        DataCell(
                          Text(
                            u['createdAt'] != null
                                ? 'Joined Member'
                                : 'System Account',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AdminTheme.muted,
                            ),
                          ),
                        ),
                        DataCell(
                          Row(
                            children: [
                              IconButton(
                                tooltip: isStaff
                                    ? 'View Profile'
                                    : 'Verify License',
                                icon: Icon(
                                  isStaff
                                      ? Icons.person_outline
                                      : Icons.verified_user_outlined,
                                  size: 18,
                                  color: AdminTheme.orangeLight,
                                ),
                                onPressed: () => _viewUserDetails(u),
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
  }

  void _showAddStaffDialog() {
    showDialog(
      context: context,
      builder: (context) => AddStaffDialog(
        onAdd: (data) async {
          await _firestoreService.createStaffMember(data);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('✅ Staff member added successfully'),
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildEmptyState(String msg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.people_outline, size: 48, color: AdminTheme.muted),
          const SizedBox(height: 12),
          Text(
            msg,
            style: const TextStyle(color: AdminTheme.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  void _viewUserDetails(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (context) => UserDetailDialog(
        user: user,
        onStatusUpdate: (status, {additionalData}) {
          _firestoreService.updateUserStatus(
            user['id'],
            status,
            additionalData: additionalData,
          );
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('✅ User status updated to $status')),
          );
        },
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color = AdminTheme.muted;
    if (status == 'verified') color = Colors.green;
    if (status == 'rejected') color = AdminTheme.red;
    if (status == 'pending') color = AdminTheme.orange;
    if (status == 'suspended') color = AdminTheme.red;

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

  Widget _buildCustomerFilterTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AdminTheme.darkBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AdminTheme.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: ['All', 'Pending', 'Verified', 'Unverified'].map((f) {
          final isSelected = _customerFilter == f;
          return GestureDetector(
            onTap: () => setState(() => _customerFilter = f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: isSelected ? AdminTheme.orange : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                f,
                style: TextStyle(
                  color: isSelected ? Colors.white : AdminTheme.muted,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 12,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class UserDetailDialog extends StatelessWidget {
  final Map<String, dynamic> user;
  final void Function(String, {Map<String, dynamic>? additionalData})
  onStatusUpdate;

  const UserDetailDialog({
    super.key,
    required this.user,
    required this.onStatusUpdate,
  });

  @override
  Widget build(BuildContext context) {
    // ... existed before ...

    final isStaff = user['role'] == 'admin' || user['role'] == 'staff';

    return Dialog(
      backgroundColor: AdminTheme.darkBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AdminTheme.line),
      ),
      child: Container(
        width: isStaff ? 400 : 700,
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isStaff ? 'STAFF PROFILE' : 'CUSTOMER VERIFICATION',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 24),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Right Side: Info
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow(
                        'Full Name',
                        '${user['firstName']} ${user['lastName']}',
                      ),
                      _buildInfoRow('Email', user['email'] ?? 'N/A'),
                      _buildInfoRow('Phone', user['phone'] ?? 'N/A'),
                      if (!isStaff)
                        _buildInfoRow(
                          'License #',
                          user['licenseNumber'] ?? 'N/A',
                        ),
                      if (!isStaff && user['licenseExpiryDate'] != null)
                        _buildInfoRow('License Expiry', () {
                          final d = DateTime.tryParse(
                            user['licenseExpiryDate'].toString(),
                          );
                          if (d == null) return 'N/A';
                          final expired = d.isBefore(DateTime.now());
                          return '${d.month}/${d.day}/${d.year}${expired ? ' (EXPIRED)' : ''}';
                        }()),
                      if (isStaff)
                        _buildInfoRow(
                          'Role',
                          (user['role']?.toString().toUpperCase() ??
                              'STAFF MEMBERS'),
                        ),

                      const SizedBox(height: 24),
                      if (!isStaff) ...[
                        const Text(
                          'KYC VERIFICATION ACTIONS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AdminTheme.orangeLight,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => onStatusUpdate('verified'),
                                icon: const Icon(Icons.check_circle),
                                label: const Text('Verify'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 20,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => onStatusUpdate('rejected'),
                                icon: const Icon(Icons.cancel),
                                label: const Text('REJECT'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AdminTheme.red,
                                  side: const BorderSide(color: AdminTheme.red),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 20,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'ACCOUNT MANAGEMENT',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AdminTheme.orangeLight,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: () => _showSuspendDialog(context),
                          icon: const Icon(Icons.block),
                          label: const Text('SUSPEND ACCOUNT'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminTheme.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 20),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!isStaff) const SizedBox(width: 32),
                // Left Side: Image (Only for customers)
                if (!isStaff)
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DRIVERS LICENSE PHOTO',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AdminTheme.muted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 300,
                          decoration: BoxDecoration(
                            color: Colors.black26,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AdminTheme.line),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child:
                                ((user['licenseImage'] != null &&
                                        user['licenseImage'].isNotEmpty) ||
                                    (user['licenseImageBase64'] != null &&
                                        user['licenseImageBase64'].isNotEmpty))
                                ? Builder(
                                    builder: (context) {
                                      try {
                                        final licenseImage =
                                            (user['licenseImage'] ??
                                                    user['licenseImageBase64'])
                                                .toString();
                                        final base64String =
                                            licenseImage.contains(',')
                                            ? licenseImage.split(',').last
                                            : licenseImage;
                                        return Image.memory(
                                          base64Decode(base64String),
                                          fit: BoxFit.contain,
                                          errorBuilder: (c, e, s) =>
                                              const Center(
                                                child: Icon(
                                                  Icons.broken_image,
                                                  size: 64,
                                                  color: AdminTheme.muted,
                                                ),
                                              ),
                                        );
                                      } catch (e) {
                                        return const Center(
                                          child: Icon(
                                            Icons.broken_image,
                                            size: 64,
                                            color: AdminTheme.muted,
                                          ),
                                        );
                                      }
                                    },
                                  )
                                : const Center(
                                    child: Text(
                                      'No photo uploaded',
                                      style: TextStyle(color: AdminTheme.muted),
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSuspendDialog(BuildContext context) {
    final noteController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AdminTheme.darkBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AdminTheme.line),
        ),
        title: const Text('Suspend Customer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Are you sure you want to suspend this user? Please provide a reason.',
              style: TextStyle(color: AdminTheme.muted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Suspension Note (Required)',
                filled: true,
                fillColor: AdminTheme.darkCard,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () {
              if (noteController.text.trim().isNotEmpty) {
                Navigator.pop(context);
                onStatusUpdate(
                  'suspended',
                  additionalData: {
                    'suspensionNote': noteController.text.trim(),
                  },
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.red),
            child: const Text('SUSPEND'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AdminTheme.muted, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class AddStaffDialog extends StatefulWidget {
  final Function(Map<String, dynamic>) onAdd;
  const AddStaffDialog({super.key, required this.onAdd});

  @override
  State<AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends State<AddStaffDialog> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final String _role = 'admin';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AdminTheme.darkBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AdminTheme.line),
      ),
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(40),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ADD NEW TEAM MEMBER',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Create a new administrative account for your staff.',
                style: TextStyle(color: AdminTheme.muted, fontSize: 13),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(child: _buildField('First Name', _firstName)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildField('Last Name', _lastName)),
                ],
              ),
              const SizedBox(height: 16),
              _buildField('Email Address', _email),
              const SizedBox(height: 16),
              _buildField('Phone Number', _phone),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'CANCEL',
                      style: TextStyle(color: AdminTheme.muted),
                    ),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        widget.onAdd({
                          'firstName': _firstName.text,
                          'lastName': _lastName.text,
                          'email': _email.text,
                          'phone': _phone.text,
                          'role': _role,
                        });
                        Navigator.pop(context);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminTheme.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 20,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('CREATE ACCOUNT'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: AdminTheme.muted,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: (v) => v!.isEmpty ? 'Required' : null,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.black26,
            hintText: 'Enter $label',
            hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AdminTheme.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AdminTheme.line),
            ),
          ),
        ),
      ],
    );
  }
}
