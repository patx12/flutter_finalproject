import 'package:flutter/material.dart';
import 'package:admin_web/core/services/firestore_service.dart';
import 'package:admin_web/core/theme/admin_theme.dart';

class ReturnDialog extends StatefulWidget {
  final Map<String, dynamic> booking;
  const ReturnDialog({super.key, required this.booking});

  @override
  State<ReturnDialog> createState() => _ReturnDialogState();
}

class _ReturnDialogState extends State<ReturnDialog> {
  final FirestoreService _firestoreService = FirestoreService();
  final _odoController = TextEditingController();
  final _fuelController = TextEditingController(text: '100');
  final _damageController = TextEditingController();
  bool _isSaving = false;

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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'VEHICLE RETURN INSPECTION',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Processing return for ${widget.booking['vehicleName']}',
              style: const TextStyle(color: AdminTheme.muted),
            ),
            const Divider(height: 48, color: AdminTheme.line),

            _buildInputLabel('NEW ODOMETER READING (KM)'),
            TextField(
              controller: _odoController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'e.g. 15450'),
            ),
            const SizedBox(height: 24),

            _buildInputLabel('FUEL LEVEL (%)'),
            TextField(
              controller: _fuelController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'e.g. 100'),
            ),
            const SizedBox(height: 24),

            _buildInputLabel('DAMAGE INSPECTION NOTES'),
            TextField(
              controller: _damageController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Describe any new dents or state "No new damage"',
              ),
            ),
            const SizedBox(height: 32),

            ElevatedButton(
              onPressed: _isSaving ? null : _submitReturn,
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminTheme.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'FINALIZE RETURN',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: AdminTheme.orangeLight,
        ),
      ),
    );
  }

  void _submitReturn() async {
    if (_odoController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Please enter the new odometer reading.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final inspection = {
        'type': 'return',
        'date': DateTime.now().toIso8601String().split('T')[0],
        'odometer': int.parse(_odoController.text),
        'fuel': int.parse(_fuelController.text),
        'notes': _damageController.text,
      };

      await _firestoreService.completeReturn(
        bookingId: widget.booking['id'],
        vehicleId: widget.booking['vehicleId'],
        inspection: inspection,
        newOdometer: int.parse(_odoController.text),
      );

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '✅ Return completed! Vehicle is now available for rent.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error processing return: $e'),
          backgroundColor: AdminTheme.red,
        ),
      );
    }
  }
}
