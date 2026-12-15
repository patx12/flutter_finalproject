import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:admin_web/core/services/firestore_service.dart';
import 'package:admin_web/core/theme/admin_theme.dart';
import 'package:admin_web/ui/inventory/add_edit_vehicle_dialog.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  Future<void> _seedFleet() async {
    final CollectionReference vehicles = FirebaseFirestore.instance.collection(
      'vehicles',
    );

    final List<Map<String, dynamic>> premiumCars = [
      {
        'name': 'Land Cruiser V8',
        'brand': 'Toyota',
        'type': 'SUV',
        'transmission': 'Automatic',
        'fuel': 'Diesel',
        'capacity': 7,
        'pricePerDay': 6500.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1594535182308-8ffefbb661e1?w=800',
        'odometer': 12000,
        'status': 'available',
        'plateNumber': 'LND-888',
      },
      {
        'name': 'Civic Type R',
        'brand': 'Honda',
        'type': 'Sport',
        'transmission': 'Manual',
        'fuel': 'Gasoline',
        'capacity': 4,
        'pricePerDay': 4500.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1592193333201-d0092c72b225?w=800',
        'odometer': 5400,
        'status': 'available',
        'plateNumber': 'CTR-001',
      },
      {
        'name': 'Mustang GT',
        'brand': 'Ford',
        'type': 'Sport',
        'transmission': 'Automatic',
        'fuel': 'Gasoline',
        'capacity': 4,
        'pricePerDay': 5500.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1494976388531-d1058494cdd8?w=800',
        'odometer': 2100,
        'status': 'available',
        'plateNumber': 'GT-500',
      },
      {
        'name': 'Vios XLE',
        'brand': 'Toyota',
        'type': 'Sedan',
        'transmission': 'Automatic',
        'fuel': 'Gasoline',
        'capacity': 5,
        'pricePerDay': 1500.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1617788138017-80ad40651399?w=800',
        'odometer': 24000,
        'status': 'available',
        'plateNumber': 'VOS-123',
      },
    ];

    try {
      for (var car in premiumCars) {
        await vehicles.add(car);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('💎 High-Grade Fleet seeded successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Seeding failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(40.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Vehicle Inventory',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Manage your fleet assets and real-time availability',
                    style: TextStyle(color: AdminTheme.muted, fontSize: 14),
                  ),
                ],
              ),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => const AddEditVehicleDialog(),
                      ).then((result) {
                        if (result != null && context.mounted) {
                          _firestoreService.addVehicle(result);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('✅ Vehicle added to inventory'),
                            ),
                          );
                        }
                      });
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('ADD NEW VEHICLE'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminTheme.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 22,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 48),

          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _firestoreService.getVehicleStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AdminTheme.orange),
                  );
                }

                // Surface Firestore failures instead of silently showing an empty fleet.
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off_outlined,
                            size: 64,
                            color: AdminTheme.red,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Could not load vehicles',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AdminTheme.muted,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Check the Firebase project in firebase_options.dart and firestore.rules.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white24,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.done &&
                    !snapshot.hasData) {
                  return const Center(
                    child: Text(
                      'Vehicle stream closed without data. Is Firebase initialized?',
                      style: TextStyle(color: AdminTheme.red),
                    ),
                  );
                }

                final vehicles = snapshot.data ?? [];

                if (vehicles.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.directions_car_outlined,
                          size: 80,
                          color: AdminTheme.muted.withValues(alpha: 0.1),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'No vehicles found',
                          style: TextStyle(
                            color: AdminTheme.muted,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Get started by adding your first car or use our AI fleet.',
                          style: TextStyle(color: Colors.white24),
                        ),
                        const SizedBox(height: 32),
                        TextButton.icon(
                          onPressed: () => _seedFleet(),
                          icon: const Icon(
                            Icons.auto_awesome,
                            color: AdminTheme.orange,
                          ),
                          label: const Text(
                            'SEED PREMIUM AI FLEET',
                            style: TextStyle(
                              color: AdminTheme.orange,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AdminTheme.darkCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AdminTheme.line),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 40,
                        offset: const Offset(0, 20),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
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
                              columnSpacing: 24,
                              headingRowHeight: 64,
                              dataRowMinHeight: 80,
                              dataRowMaxHeight: 80,
                              headingRowColor: WidgetStateProperty.all(
                                AdminTheme.line.withValues(alpha: 0.2),
                              ),
                              columns: const [
                                DataColumn(
                                  label: Text(
                                    'IMAGE',
                                    style: TextStyle(
                                      color: AdminTheme.orangeLight,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'VEHICLE DETAILS',
                                    style: TextStyle(
                                      color: AdminTheme.orangeLight,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'PLATE #',
                                    style: TextStyle(
                                      color: AdminTheme.orangeLight,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'STATUS',
                                    style: TextStyle(
                                      color: AdminTheme.orangeLight,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'ACTIONS',
                                    style: TextStyle(
                                      color: AdminTheme.orangeLight,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                              ],
                              rows: vehicles
                                  .map((v) => _buildDataRow(v))
                                  .toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  DataRow _buildDataRow(Map<String, dynamic> vehicle) {
    final name = vehicle['name'] ?? 'Unknown';
    final type = vehicle['type'] ?? 'Unknown';
    final brand = vehicle['brand'] ?? '';
    final plate = vehicle['plateNumber'] ?? 'N/A';
    final status = vehicle['status'] ?? 'available';
    final id = vehicle['id'];
    final imageUrl = vehicle['imageUrl'] ?? '';

    Color statusColor;
    switch (status.toLowerCase()) {
      case 'available':
        statusColor = AdminTheme.green;
        break;
      case 'rented':
        statusColor = AdminTheme.orange;
        break;
      case 'retired':
      case 'deactivated':
      case 'unavailable':
        statusColor = AdminTheme.muted;
        break;
      case 'maintenance':
        statusColor = const Color(0xFFFFD600);
        break;
      default:
        statusColor = AdminTheme.muted;
    }

    return DataRow(
      cells: [
        DataCell(
          Container(
            width: 80,
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Colors.black26,
              border: Border.all(color: AdminTheme.line),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.broken_image_outlined,
                  size: 20,
                  color: AdminTheme.muted,
                ),
              ),
            ),
          ),
        ),
        DataCell(
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$brand • $type',
                style: const TextStyle(color: AdminTheme.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        DataCell(
          Text(
            plate,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              letterSpacing: 0.5,
            ),
          ),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: statusColor.withValues(alpha: 0.2)),
            ),
            child: Text(
              status.toUpperCase(),
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.bold,
                fontSize: 10,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
        DataCell(
          Row(
            children: [
              _buildActionButton(
                icon: Icons.edit_rounded,
                color: Colors.white70,
                tooltip: 'Edit Vehicle',
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) =>
                        AddEditVehicleDialog(initialData: vehicle),
                  ).then((result) {
                    if (result != null && mounted) {
                      _firestoreService.updateVehicle(id, result);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('✅ Vehicle updated successfully'),
                        ),
                      );
                    }
                  });
                },
              ),
              const SizedBox(width: 8),
              _buildActionButton(
                icon:
                    (status.toLowerCase() == 'retired' ||
                        status.toLowerCase() == 'deactivated')
                    ? Icons.play_arrow_rounded
                    : Icons.block_rounded,
                color:
                    (status.toLowerCase() == 'retired' ||
                        status.toLowerCase() == 'deactivated')
                    ? AdminTheme.green
                    : AdminTheme.red,
                tooltip:
                    (status.toLowerCase() == 'retired' ||
                        status.toLowerCase() == 'deactivated')
                    ? 'Activate Vehicle'
                    : 'Retire Vehicle',
                onTap: () {
                  final isRetired =
                      status.toLowerCase() == 'retired' ||
                      status.toLowerCase() == 'deactivated';
                  final newStatus = isRetired ? 'available' : 'retired';
                  _firestoreService.updateVehicle(id, {'status': newStatus});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Vehicle ${newStatus == 'available' ? 'activated' : 'retired'}',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border.all(color: AdminTheme.line),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Tooltip(
            message: tooltip,
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }
}
