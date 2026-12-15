import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/main_navigation_screen.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/notification_bell.dart';
import 'package:orange_crush_mobile/features/cars/ui/vehicle_detail_screen.dart';
import 'package:orange_crush_mobile/data/models/models.dart';

class FleetCatalogScreen extends StatefulWidget {
  const FleetCatalogScreen({super.key});

  @override
  State<FleetCatalogScreen> createState() => _FleetCatalogScreenState();
}

class _FleetCatalogScreenState extends State<FleetCatalogScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();
  StreamSubscription<List<Vehicle>>? _vehiclesSubscription;

  List<Vehicle> _allVehicles = [];
  bool _isLoading = true;

  String _searchQuery = '';
  String _selectedType = 'All';
  DateTime? _pickupDate;
  DateTime? _returnDate;

  final List<String> _filters = ['All', 'Sedan', 'SUV', 'Pickup'];

  @override
  void initState() {
    super.initState();
    _loadVehicles();
  }

  @override
  void dispose() {
    _vehiclesSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _loadVehicles() {
    _vehiclesSubscription = _firestoreService.getVehicles().listen((list) {
      if (!mounted) return;
      setState(() {
        _allVehicles = list;
        _isLoading = false;
      });
    });
  }

  List<Vehicle> get _filteredVehicles {
    return _allVehicles.where((vehicle) {
      // Exclude retired / deactivated vehicles
      final status = vehicle.status.toLowerCase();
      if (status == 'retired' || status == 'deactivated') return false;

      // Type filter
      if (_selectedType != 'All') {
        if (_selectedType == 'Pickup') {
          if (!vehicle.type.toLowerCase().contains('pickup')) return false;
        } else if (vehicle.type.toLowerCase() != _selectedType.toLowerCase()) {
          return false;
        }
      }

      // Keyword search
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchName = vehicle.name.toLowerCase().contains(q);
        final matchBrand = vehicle.brand.toLowerCase().contains(q);
        final matchType = vehicle.type.toLowerCase().contains(q);
        if (!matchName && !matchBrand && !matchType) return false;
      }

      return true;
    }).toList();
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _pickupDate != null && _returnDate != null
          ? DateTimeRange(start: _pickupDate!, end: _returnDate!)
          : null,
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: AppTheme.dark,
            canvasColor: AppTheme.dialog,
            dialogTheme: const DialogThemeData(
              backgroundColor: AppTheme.dialog,
              surfaceTintColor: Colors.transparent,
            ),
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.orange,
              onPrimary: Colors.white,
              surface: AppTheme.dialog,
              onSurface: AppTheme.text,
              secondary: AppTheme.orangeLight,
            ),
            datePickerTheme: const DatePickerThemeData(
              backgroundColor: AppTheme.dialog,
              surfaceTintColor: Colors.transparent,
              headerBackgroundColor: AppTheme.dialog,
              headerForegroundColor: Colors.white,
              rangeSelectionBackgroundColor: Color(0x33FF6B00),
              todayForegroundColor: WidgetStatePropertyAll(
                AppTheme.orangeLight,
              ),
              todayBorder: BorderSide(color: AppTheme.orange),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _pickupDate = picked.start;
        _returnDate = picked.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicles = _filteredVehicles;
    final isVerified = sessionUser.kycStatus == 'verified';

    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/icon/logo_mark.png',
              width: 32,
              height: 32,
              filterQuality: FilterQuality.high,
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'OrangeCrush',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          const NotificationBell(),
          IconButton(
            tooltip: 'Select Rental Dates',
            icon: Icon(
              Icons.calendar_month,
              color: _pickupDate != null ? AppTheme.orange : AppTheme.muted,
            ),
            onPressed: _selectDateRange,
          ),
        ],
      ),
      body: Column(
        children: [
          if (!isVerified) _buildKycBanner(),
          // ── SEARCH BAR (Matches Wireframe Page 9) ──
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val.trim()),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search vehicles...',
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: Colors.white54),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.clear,
                          color: Colors.white54,
                          size: 18,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppTheme.darkCard,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppTheme.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppTheme.line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppTheme.orange),
                ),
              ),
            ),
          ),

          // ── FILTER CHIPS: All, Sedan, SUV, Pickup (Matches Wireframe Page 9) ──
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 4.0,
            ),
            child: Row(
              children: _filters.map((filter) {
                final isSelected = _selectedType == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(
                      filter,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppTheme.muted,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 13,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: AppTheme.orange,
                    backgroundColor: AppTheme.darkCard,
                    side: BorderSide(
                      color: isSelected ? AppTheme.orange : AppTheme.line,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedType = filter);
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          if (_pickupDate != null && _returnDate != null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 6.0,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_available,
                    color: AppTheme.orangeLight,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Dates: ${_pickupDate!.month}/${_pickupDate!.day} - ${_returnDate!.month}/${_returnDate!.day}',
                      style: const TextStyle(
                        color: AppTheme.orangeLight,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => setState(() {
                      _pickupDate = null;
                      _returnDate = null;
                    }),
                    child: const Text(
                      'Clear',
                      style: TextStyle(color: AppTheme.muted, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 8),

          // ── VEHICLE LIST / CARDS ──
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppTheme.orange),
                  )
                : vehicles.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.directions_car_outlined,
                          size: 64,
                          color: AppTheme.muted,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No vehicles found for "$_selectedType"',
                          style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: vehicles.length,
                    itemBuilder: (context, index) {
                      final vehicle = vehicles[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: AppTheme.line),
                        ),
                        color: AppTheme.darkCard,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => VehicleDetailScreen(
                                  vehicle: vehicle,
                                  initialPickupDate: _pickupDate,
                                  initialReturnDate: _returnDate,
                                ),
                              ),
                            );
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Vehicle Image
                              SizedBox(
                                height: 180,
                                width: double.infinity,
                                child: _buildVehicleImage(vehicle.imageUrl),
                              ),
                              // Details
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            vehicle.name,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${vehicle.brand} • ${vehicle.type} • ${vehicle.capacity} seats',
                                            style: const TextStyle(
                                              color: AppTheme.muted,
                                              fontSize: 12,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '₱${vehicle.pricePerDay.toStringAsFixed(0)}',
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w900,
                                            color: AppTheme.orangeLight,
                                          ),
                                        ),
                                        const Text(
                                          '/ day',
                                          style: TextStyle(
                                            color: AppTheme.muted,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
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

  Widget _buildVehicleImage(String url) {
    if (url.isEmpty) {
      return Container(
        color: const Color(0xFF131526),
        child: const Icon(
          Icons.directions_car,
          color: Colors.white24,
          size: 48,
        ),
      );
    }

    if (url.startsWith('data:image')) {
      try {
        final base64String = url.split(',').last;
        return Image.memory(
          base64Decode(base64String),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
        );
      } catch (_) {
        return _buildPlaceholder();
      }
    }

    return Image.network(
      url,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: const Color(0xFF131526),
          child: const Center(
            child: CircularProgressIndicator(
              color: AppTheme.orange,
              strokeWidth: 2,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: const Color(0xFF131526),
      child: const Center(
        child: Icon(Icons.directions_car, color: Colors.white24, size: 48),
      ),
    );
  }

  /// KYC blocks booking, not browsing. Keep the fleet visible and remind the
  /// customer to submit their driver's license before they try to reserve.
  Widget _buildKycBanner() {
    final isPending = sessionUser.kycStatus == 'pending';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: (isPending ? AppTheme.yellow : AppTheme.orange).withValues(
          alpha: 0.1,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (isPending ? AppTheme.yellow : AppTheme.orange).withValues(
            alpha: 0.4,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isPending ? Icons.hourglass_top_rounded : Icons.badge_outlined,
            color: isPending ? AppTheme.yellow : AppTheme.orangeLight,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isPending
                  ? 'KYC under review. You can browse the fleet; booking unlocks once verified.'
                  : 'KYC Verification Required to book. Browse freely, then submit your license in Profile.',
              style: TextStyle(
                color: isPending ? AppTheme.yellow : AppTheme.orangeLight,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              context
                  .findAncestorStateOfType<MainNavigationScreenState>()
                  ?.setIndex(3);
            },
            child: Text(
              isPending ? 'Status' : 'Submit KYC',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
