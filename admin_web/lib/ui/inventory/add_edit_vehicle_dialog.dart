import 'package:flutter/foundation.dart';
import 'package:admin_web/core/services/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:admin_web/core/theme/admin_theme.dart';
import 'vehicle_image_picker_web.dart'
    if (dart.library.io) 'vehicle_image_picker_stub.dart';

class AddEditVehicleDialog extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  const AddEditVehicleDialog({super.key, this.initialData});

  @override
  State<AddEditVehicleDialog> createState() => _AddEditVehicleDialogState();
}

class _AddEditVehicleDialogState extends State<AddEditVehicleDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _brandController;
  late TextEditingController _plateController;
  late TextEditingController _rateController;
  late TextEditingController _odometerController;
  late TextEditingController _imageUrlController;

  String _type = 'Sedan';
  String _transmission = 'Automatic';
  String _fuel = 'Gasoline';
  int _capacity = 5;
  bool _isProcessing = false;
  bool _isSaving = false;

  // Compressed JPEG bytes ready to upload
  Uint8List? _compressedBytes;
  // Blob URL for instant local preview
  String? _blobPreviewUrl;
  String? _localFileName;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialData?['name']);
    _brandController = TextEditingController(
      text: widget.initialData?['brand']?.toString(),
    );
    _plateController = TextEditingController(
      text: widget.initialData?['plateNumber']?.toString(),
    );
    _rateController = TextEditingController(
      text: widget.initialData?['pricePerDay']?.toString(),
    );
    _odometerController = TextEditingController(
      text: widget.initialData?['odometer']?.toString() ?? '0',
    );
    _imageUrlController = TextEditingController(
      text: widget.initialData?['imageUrl'],
    );
    _imageUrlController.addListener(() => setState(() {}));

    if (widget.initialData != null) {
      final String incomingType = widget.initialData!['type'] ?? 'Sedan';
      const availableTypes = [
        'Sedan',
        'SUV',
        'Pickup',
        'Van',
        'Crossover',
        'Sport',
        'Hatchback',
        'Luxury',
      ];
      _type = availableTypes.contains(incomingType) ? incomingType : 'Sedan';
      _transmission = widget.initialData!['transmission'] ?? 'Automatic';
      _fuel = widget.initialData!['fuel'] ?? 'Gasoline';
      _capacity = widget.initialData!['capacity'] ?? 5;
    }
  }

  @override
  void dispose() {
    if (_blobPreviewUrl != null) revokeVehicleImagePreview(_blobPreviewUrl!);
    super.dispose();
  }

  /// Step 1: Pick file, compress via Canvas → store bytes for upload
  Future<void> _pickAndCompressImage() async {
    if (_blobPreviewUrl != null) {
      revokeVehicleImagePreview(_blobPreviewUrl!);
      _blobPreviewUrl = null;
    }

    setState(() => _isProcessing = true);
    try {
      final result = await pickAndCompressVehicleImage();
      if (!mounted) {
        if (result != null) revokeVehicleImagePreview(result.previewUrl);
        return;
      }
      if (result == null) {
        setState(() => _isProcessing = false);
        return;
      }

      setState(() {
        _compressedBytes = result.bytes;
        _blobPreviewUrl = result.previewUrl;
        _localFileName = result.fileName;
        _imageUrlController.text = '';
        _isProcessing = false;
      });
    } catch (e) {
      debugPrint('Photo upload failed: $e');
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot read this image format. Try a JPG or PNG.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Step 2: Upload via StorageService (Smart Fallback)
  Future<String?> _uploadToStorage(Uint8List bytes) async {
    try {
      final String plateNumber = _plateController.text.trim().isEmpty
          ? 'vehicle'
          : _plateController.text.trim();
      final url = await StorageService().uploadVehiclePhoto(bytes, plateNumber);
      return url;
    } catch (e) {
      debugPrint('Photo upload failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Photo upload failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isSaving = false);
      }
      return null;
    }
  }

  Widget _buildImagePreview() {
    if (_isProcessing) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Compressing…', style: TextStyle(color: AdminTheme.muted)),
          ],
        ),
      );
    }

    if (_blobPreviewUrl != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            _blobPreviewUrl!,
            fit: BoxFit.cover,
            errorBuilder: (c, e, s) => const Center(
              child: Icon(
                Icons.broken_image_outlined,
                size: 36,
                color: AdminTheme.muted,
              ),
            ),
          ),
          Positioned(
            bottom: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 13),
                  const SizedBox(width: 5),
                  Text(
                    'Ready to upload: ${_localFileName ?? ''}',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (_imageUrlController.text.isNotEmpty) {
      return Image.network(
        _imageUrlController.text,
        fit: BoxFit.cover,
        width: double.infinity,
        loadingBuilder: (c, child, lp) => lp == null
            ? child
            : const Center(child: CircularProgressIndicator()),
        errorBuilder: (c, e, s) => const Center(
          child: Icon(
            Icons.broken_image_outlined,
            size: 36,
            color: AdminTheme.muted,
          ),
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.add_a_photo_outlined,
            size: 44,
            color: AdminTheme.muted,
          ),
          const SizedBox(height: 12),
          const Text(
            'No photo selected',
            style: TextStyle(color: AdminTheme.muted, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap UPLOAD or paste a URL below',
            style: TextStyle(
              color: AdminTheme.muted.withValues(alpha: 0.6),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AdminTheme.darkBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AdminTheme.line),
      ),
      child: Container(
        width: 620,
        padding: const EdgeInsets.all(40),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.initialData == null
                          ? 'ADD NEW VEHICLE'
                          : 'EDIT VEHICLE',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Preview box
                Container(
                  height: 260,
                  decoration: BoxDecoration(
                    color: AdminTheme.darkCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _blobPreviewUrl != null
                          ? Colors.green.withValues(alpha: 0.5)
                          : AdminTheme.line,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _buildImagePreview(),
                  ),
                ),
                const SizedBox(height: 16),

                // URL + Upload row
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _imageUrlController,
                        decoration: InputDecoration(
                          labelText: 'Photo URL (optional)',
                          labelStyle: const TextStyle(
                            color: AdminTheme.muted,
                            fontSize: 12,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AdminTheme.line,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AdminTheme.orange,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: (_isProcessing || _isSaving)
                          ? null
                          : _pickAndCompressImage,
                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                      label: const Text('UPLOAD'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminTheme.darkCard,
                        foregroundColor: AdminTheme.orange,
                        side: const BorderSide(color: AdminTheme.orange),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 18,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Fields
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        _nameController,
                        'Vehicle Model (e.g. Vios)',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        _brandController,
                        'Brand (e.g. Toyota)',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(_plateController, 'Plate Number'),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        _rateController,
                        'Daily Rate (₱)',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                const Text(
                  'Specifications',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AdminTheme.orangeLight,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildDropdown(
                        'Type',
                        [
                          'Sedan',
                          'SUV',
                          'Pickup',
                          'Van',
                          'Crossover',
                          'Sport',
                          'Hatchback',
                          'Luxury',
                        ],
                        _type,
                        (v) => setState(() => _type = v!),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildDropdown(
                        'Fuel',
                        ['Gasoline', 'Diesel', 'Hybrid', 'Electric'],
                        _fuel,
                        (v) => setState(() => _fuel = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),

                // Save button
                ElevatedButton(
                  onPressed: (_isProcessing || _isSaving)
                      ? null
                      : () async {
                          if (!_formKey.currentState!.validate()) return;
                          setState(() => _isSaving = true);

                          String finalImageUrl = _imageUrlController.text;

                          // If local bytes exist → upload via SDK, get real HTTPS URL
                          if (_compressedBytes != null) {
                            final uploadedUrl = await _uploadToStorage(
                              _compressedBytes!,
                            );
                            if (uploadedUrl != null) {
                              finalImageUrl = uploadedUrl;
                            } else if (mounted) {
                              setState(() => _isSaving = false);
                              return;
                            }
                          }

                          if (finalImageUrl.isEmpty) {
                            finalImageUrl =
                                'https://images.weserv.nl/?url=https://images.unsplash.com/photo-1541443131876-db762888981b?w=600';
                          }

                          if (context.mounted) {
                            Navigator.pop(context, {
                              'name': _nameController.text,
                              'brand': _brandController.text,
                              'plateNumber': _plateController.text,
                              'pricePerDay':
                                  double.tryParse(_rateController.text) ?? 0.0,
                              'odometer':
                                  int.tryParse(_odometerController.text) ?? 0,
                              'imageUrl': finalImageUrl,
                              'type': _type,
                              'fuel': _fuel,
                              'transmission': _transmission,
                              'capacity': _capacity,
                              'status':
                                  widget.initialData?['status'] ?? 'available',
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminTheme.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSaving
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            ),
                            SizedBox(width: 12),
                            Text(
                              'UPLOADING TO FIREBASE…',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        )
                      : Text(
                          widget.initialData == null
                              ? 'SAVE VEHICLE'
                              : 'UPDATE VEHICLE',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AdminTheme.muted, fontSize: 13),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AdminTheme.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AdminTheme.orange),
        ),
      ),
      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
    );
  }

  Widget _buildDropdown(
    String label,
    List<String> items,
    String value,
    void Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AdminTheme.muted, fontSize: 11),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: AdminTheme.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              items: items
                  .map(
                    (i) => DropdownMenuItem(
                      value: i,
                      child: Text(i, style: const TextStyle(fontSize: 14)),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
