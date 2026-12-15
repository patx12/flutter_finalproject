import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:admin_web/core/theme/admin_theme.dart';

class TermsEditorScreen extends StatefulWidget {
  const TermsEditorScreen({super.key});

  @override
  State<TermsEditorScreen> createState() => _TermsEditorScreenState();
}

class _TermsEditorScreenState extends State<TermsEditorScreen> {
  final _controller = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTerms();
  }

  void _loadTerms() async {
    final doc = await FirebaseFirestore.instance
        .collection('settings')
        .doc('terms_and_conditions')
        .get();
    if (doc.exists && (doc.data()?['text']?.toString().isNotEmpty ?? false)) {
      _controller.text = doc.data()?['text'] ?? '';
    } else {
      _controller.text = '''1. Subscription Model
The tenant agrees to a recurring monthly fee of ₱2,499.00. Access to the admin dashboard will be automatically suspended if payment is not received within 3 days of the billing date.

2. Platform Usage
The system is provided as-is. The tenant is responsible for managing their own vehicle inventory, bookings, and customer data compliance.

3. Super Admin Authority
The Super Admin reserves the right to suspend or terminate any tenant node found to be in violation of local car rental regulations or engaging in fraudulent activity.

4. Data & Privacy
Tenant data is encrypted and stored securely. Super Admin does not access individual customer PII except for system-wide auditing and security purposes.

5. Support & Maintenance
System updates and maintenance are performed by the Super Admin team. Scheduled downtime will be communicated 24 hours in advance.''';
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AdminTheme.orange),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TERMS & CONDITIONS',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Review the SaaS subscription and platform usage agreement.',
              style: TextStyle(color: AdminTheme.muted),
            ),
          ],
        ),
        const SizedBox(height: 32),

        Expanded(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AdminTheme.darkCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminTheme.line),
            ),
            child: TextField(
              controller: _controller,
              maxLines: null,
              expands: true,
              readOnly: true,
              style: const TextStyle(height: 1.6, fontSize: 15),
              decoration: const InputDecoration(
                border: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
