import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:admin_web/core/theme/admin_theme.dart';
import 'package:admin_web/core/services/firestore_service.dart';

class PickupInspectionForm extends StatefulWidget {
  final Map<String, dynamic> booking;
  const PickupInspectionForm({super.key, required this.booking});

  @override
  State<PickupInspectionForm> createState() => _PickupInspectionFormState();
}

class _PickupInspectionFormState extends State<PickupInspectionForm> {
  final _odoController = TextEditingController();
  final _fuelController = TextEditingController(
    text: '100',
  ); // Default full tank
  final _notesController = TextEditingController();
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AdminTheme.darkBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AdminTheme.line),
      ),
      title: const Text(
        'STEP 1: PICKUP INSPECTION',
        style: TextStyle(
          color: AdminTheme.orange,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Verify condition and metrics before releasing the keys.',
              style: TextStyle(color: AdminTheme.muted, fontSize: 13),
            ),
            const SizedBox(height: 24),
            _buildField(
              'START ODOMETER (KM)',
              _odoController,
              'Current mileage',
              icon: Icons.speed,
            ),
            const SizedBox(height: 16),
            _buildField(
              'FUEL LEVEL (%)',
              _fuelController,
              'e.g. 100 for full',
              icon: Icons.local_gas_station,
            ),
            const SizedBox(height: 16),
            _buildField(
              'INSPECTION NOTES',
              _notesController,
              'Any scratches or pending issues...',
              icon: Icons.edit_note,
              maxLines: 3,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AdminTheme.muted),
          ),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _saveInspection,
          style: ElevatedButton.styleFrom(
            backgroundColor: AdminTheme.orange,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text(
                  'Complete Inspection',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }

  Widget _buildField(
    String label,
    TextEditingController controller,
    String hint, {
    IconData? icon,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: AdminTheme.muted,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: icon != null
                ? Icon(icon, color: AdminTheme.muted, size: 18)
                : null,
            filled: true,
            fillColor: AdminTheme.darkCard,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  void _saveInspection() async {
    if (_odoController.text.isEmpty || _fuelController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Please fill in Odometer and Fuel level.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final inspection = {
      'type': 'pickup',
      'date': DateTime.now().toIso8601String(),
      'odometer': int.tryParse(_odoController.text) ?? 0,
      'fuel': int.tryParse(_fuelController.text) ?? 100,
      'notes': _notesController.text,
    };

    final service = FirestoreService();
    await service.updateBookingStatus(
      widget.booking['id'],
      'active',
      additionalData: {
        'inspections': FieldValue.arrayUnion([inspection]),
      },
    );

    if (!mounted) return;
    Navigator.pop(context, true);
  }
}
