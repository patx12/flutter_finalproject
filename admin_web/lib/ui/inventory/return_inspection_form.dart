import 'package:flutter/material.dart';
import 'package:admin_web/core/theme/admin_theme.dart';
import 'package:admin_web/core/services/firestore_service.dart';

class ReturnInspectionForm extends StatefulWidget {
  final Map<String, dynamic> booking;
  const ReturnInspectionForm({super.key, required this.booking});

  @override
  State<ReturnInspectionForm> createState() => _ReturnInspectionFormState();
}

class _ReturnInspectionFormState extends State<ReturnInspectionForm> {
  final _formKey = GlobalKey<FormState>();
  final _odometerController = TextEditingController();
  final _fuelController = TextEditingController();
  final _notesController = TextEditingController();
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
        padding: const EdgeInsets.all(32),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'VEHICLE RETURN INSPECTION',
                style: TextStyle(
                  color: AdminTheme.orange,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Recording return for ${widget.booking['vehicleName']}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Divider(height: 40, color: AdminTheme.line),

              const Text(
                'RETURN ODOMETER (KM)',
                style: TextStyle(fontSize: 10, color: AdminTheme.muted),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _odometerController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'e.g., 15450'),
                validator: (v) => v!.isEmpty ? 'Odometer required' : null,
              ),
              const SizedBox(height: 20),

              const Text(
                'FUEL LEVEL (%)',
                style: TextStyle(fontSize: 10, color: AdminTheme.muted),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _fuelController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'e.g., 100'),
                validator: (v) =>
                    v!.isEmpty ? 'Fuel percentage required' : null,
              ),
              const SizedBox(height: 20),

              const Text(
                'INSPECTION NOTES / DAMAGES',
                style: TextStyle(fontSize: 10, color: AdminTheme.muted),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText:
                      'Describe scratches, dents, or overall condition...',
                ),
              ),

              const SizedBox(height: 40),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                      ),
                      child: const Text(
                        'CANCEL',
                        style: TextStyle(color: AdminTheme.muted),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saveInspection,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminTheme.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                      ),
                      child: _isSaving
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              'SUBMIT RETURN',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _saveInspection() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final firestore = FirestoreService();
    final newOdometer = int.tryParse(_odometerController.text) ?? 0;

    // Simple penalty calculation
    double penalty = 0;
    final fuel = int.tryParse(_fuelController.text) ?? 100;
    if (fuel < 100) {
      penalty += (100 - fuel) * 50; // 50 PHP per 1% fuel missing
    }

    final inspection = {
      'type': 'return',
      'date': DateTime.now().toIso8601String().split('T')[0],
      'odometer': newOdometer,
      'fuel': fuel,
      'penaltyAmount': penalty,
      'notes': _notesController.text,
    };

    try {
      await firestore.completeReturn(
        bookingId: widget.booking['id'],
        vehicleId: widget.booking['vehicleId'],
        inspection: inspection,
        newOdometer: newOdometer,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ Return completed! ${penalty > 0 ? 'Penalty: ₱$penalty' : ''}',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: AdminTheme.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
