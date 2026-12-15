import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/features/auth/data/auth_repository.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/data/models/models.dart';
import 'package:orange_crush_mobile/features/cars/ui/availability_calendar.dart';

class VehicleDetailScreen extends StatefulWidget {
  final Vehicle vehicle;
  final DateTime? initialPickupDate;
  final DateTime? initialReturnDate;
  const VehicleDetailScreen({
    super.key,
    required this.vehicle,
    this.initialPickupDate,
    this.initialReturnDate,
  });

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  DateTime? _pickupDate;
  DateTime? _returnDate;

  @override
  void initState() {
    super.initState();
    _pickupDate = widget.initialPickupDate;
    _returnDate = widget.initialReturnDate;
    _syncKyc();
  }

  void _syncKyc() {
    final uid = sessionUser.uid.isNotEmpty
        ? sessionUser.uid
        : FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) {
      _firestoreService.getUserStream(uid).listen((data) {
        if (!mounted) return;
        final kyc = data['kycStatus']?.toString();
        if (kyc != null && kyc != sessionUser.kycStatus) {
          setState(() {
            sessionUser.kycStatus = kyc;
          });
        }
      });
    }
  }

  int get _rentalDays {
    if (_pickupDate == null || _returnDate == null) return 0;
    final diff = _returnDate!.difference(_pickupDate!).inDays;
    return diff <= 0 ? 1 : diff;
  }

  /// Tapping a free day in the availability calendar: the first tap sets the
  /// pickup date, the next tap sets the return date. Tapping a day before the
  /// current pickup restarts the range.
  void _handleCalendarDayTap(DateTime day) {
    setState(() {
      final pickup = _pickupDate;
      final hasCompleteRange = pickup != null && _returnDate != null;

      if (pickup == null || hasCompleteRange || day.isBefore(pickup)) {
        _pickupDate = day;
        _returnDate = null;
      } else {
        _returnDate = day;
      }
    });
  }

  void _handleUnavailableDayTap(DateTime day) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '📅 ${day.month}/${day.day}/${day.year} is not available. Please pick another day.',
        ),
        backgroundColor: AppTheme.red,
      ),
    );
  }

  double get _totalPrice => _rentalDays * widget.vehicle.pricePerDay;

  Future<void> _selectDates() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final pickedRange = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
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

    if (pickedRange != null) {
      // Check if selected range overlaps an existing booking
      final available = await _firestoreService.isVehicleAvailable(
        widget.vehicle.id,
        pickedRange.start,
        pickedRange.end,
      );
      if (!available) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '⚠️ Selected range overlaps with an existing booking.',
            ),
            backgroundColor: AppTheme.red,
          ),
        );
        return;
      }

      setState(() {
        _pickupDate = pickedRange.start;
        _returnDate = pickedRange.end;
      });
    }
  }

  void _confirmBooking() async {
    // Always check live data: the cached global can still say "pending" right
    // after an admin verifies the account from another device.
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: AppTheme.orange),
      ),
    );

    try {
      // Sync the latest profile from Firestore before placing the booking.
      final profile = await AuthRepository().fetchProfile();
      final authUser = FirebaseAuth.instance.currentUser;
      if (profile != null) {
        sessionUser.uid = profile['uid'] ?? authUser?.uid ?? sessionUser.uid;
        sessionUser.firstName = profile['firstName'] ?? sessionUser.firstName;
        sessionUser.lastName = profile['lastName'] ?? sessionUser.lastName;
        sessionUser.email =
            profile['email'] ?? authUser?.email ?? sessionUser.email;
        sessionUser.phone = profile['phone'] ?? sessionUser.phone;
        sessionUser.licenseNumber =
            profile['licenseNumber'] ?? sessionUser.licenseNumber;
        sessionUser.kycStatus = profile['kycStatus'] ?? sessionUser.kycStatus;
        sessionUser.tenantId = profile['tenantId'] ?? sessionUser.tenantId;
      }

      if (sessionUser.uid.isEmpty && authUser != null) {
        sessionUser.uid = authUser.uid;
      }
      if (sessionUser.email.isEmpty && authUser != null) {
        sessionUser.email = authUser.email ?? '';
      }
      if (sessionUser.tenantId.isEmpty) {
        sessionUser.tenantId = 'tenant_default';
      }

      if (sessionUser.kycStatus != 'verified') {
        if (!mounted) return;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('KYC Verification Required'),
            backgroundColor: AppTheme.red,
          ),
        );
        return;
      }

      final pickupStr =
          "${_pickupDate!.year}-${_pickupDate!.month.toString().padLeft(2, '0')}-${_pickupDate!.day.toString().padLeft(2, '0')}";
      final returnStr =
          "${_returnDate!.year}-${_returnDate!.month.toString().padLeft(2, '0')}-${_returnDate!.day.toString().padLeft(2, '0')}";

      // Final Availability Check (Anti-Double Booking)
      final available = await _firestoreService.isVehicleAvailable(
        widget.vehicle.id,
        _pickupDate!,
        _returnDate!,
      );
      if (!available) {
        if (!mounted) return;
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '⚠️ Sorry, these dates were just taken/held. Please choose other dates.',
            ),
            backgroundColor: AppTheme.red,
          ),
        );
        return;
      }

      final customerDisplayName = sessionUser.fullName.isNotEmpty
          ? sessionUser.fullName
          : (sessionUser.email.isNotEmpty ? sessionUser.email : 'Customer');

      await _firestoreService.createBooking({
        'userId': sessionUser.uid,
        'customerName': customerDisplayName,
        'tenantId': sessionUser.tenantId,
        'vehicleId': widget.vehicle.id,
        'vehicleName': '${widget.vehicle.brand} ${widget.vehicle.name}',
        'vehicle': widget.vehicle
            .toJson(), // Store full vehicle for the dashboard model
        'pickupDate': pickupStr,
        'returnDate': returnStr,
        'totalAmount': _totalPrice,
        'paidAmount': 0.0,
        'securityDeposit': 0.0,
        'status':
            'pending_payment', // Per business process, all bookings start as pending_payment
      });

      if (!mounted) return;
      Navigator.pop(context); // Close loading card

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(
            '🎉 Reservation Placed!',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your car booking has been submitted and is now pending payment.',
                style: TextStyle(color: AppTheme.text),
              ),
              SizedBox(height: 12),
              Text(
                '⚠️ IMPORTANT: You have 10 MINUTES to complete the GCash payment and upload the receipt. After 10 minutes, this hold will automatically expire and the vehicle will be released to other customers.',
                style: TextStyle(
                  color: AppTheme.orangeLight,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          backgroundColor: AppTheme.dark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppTheme.line),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text(
                'View My Rentals',
                style: TextStyle(
                  color: AppTheme.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Failed to place reservation: $e'),
          backgroundColor: AppTheme.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Builder(
                builder: (context) {
                  final imageUrl = widget.vehicle.imageUrl;

                  if (imageUrl.startsWith('data:image')) {
                    try {
                      final base64String = imageUrl.split(',').last;
                      return Image.memory(
                        base64Decode(base64String),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: AppTheme.darkCard,
                          child: const Icon(Icons.error_outline, size: 64),
                        ),
                      );
                    } catch (e) {
                      return Container(
                        color: AppTheme.darkCard,
                        child: const Icon(Icons.broken_image, size: 64),
                      );
                    }
                  }

                  return Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: AppTheme.darkCard,
                      child: const Icon(Icons.image_not_supported, size: 64),
                    ),
                  );
                },
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              // Keep the booking button above the Android/iOS system bar.
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                20 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          widget.vehicle.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.orange.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '₱${widget.vehicle.pricePerDay.toStringAsFixed(0)}/day',
                          style: const TextStyle(
                            color: AppTheme.orangeLight,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.vehicle.brand} · ${widget.vehicle.type}',
                    style: const TextStyle(color: AppTheme.muted),
                  ),
                  const Divider(height: 32, color: AppTheme.line),

                  Row(
                    children: [
                      Expanded(
                        child: _buildSpecIcon(
                          Icons.airline_seat_recline_normal,
                          '${widget.vehicle.capacity} Seats',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSpecIcon(
                          Icons.settings,
                          widget.vehicle.transmission,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSpecIcon(
                          Icons.local_gas_station,
                          widget.vehicle.fuel,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Real-time Availability Calendar
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: _firestoreService.getVehicleBookingsStream(
                      widget.vehicle.id,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.orange,
                            strokeWidth: 2,
                          ),
                        );
                      }
                      final bookings = snapshot.data ?? [];
                      return AvailabilityCalendar(
                        bookings: bookings,
                        selectedStart: _pickupDate,
                        selectedEnd: _returnDate,
                        onDaySelected: _handleCalendarDayTap,
                        onUnavailableDaySelected: _handleUnavailableDayTap,
                      );
                    },
                  ),
                  const SizedBox(height: 32),

                  // Date Picker Box
                  InkWell(
                    onTap: _selectDates,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.darkCard,
                        border: Border.all(
                          color: _pickupDate != null
                              ? AppTheme.orange.withValues(alpha: 0.3)
                              : AppTheme.line,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.date_range,
                                color: AppTheme.orange,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'SELECT RENTAL DATES',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDim,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'PICKUP',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppTheme.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _pickupDate != null
                                          ? '${_pickupDate!.month}/${_pickupDate!.day}/${_pickupDate!.year}'
                                          : 'Select date',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Icon(
                                  Icons.arrow_forward,
                                  color: AppTheme.muted,
                                  size: 16,
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'RETURN',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppTheme.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _returnDate != null
                                          ? '${_returnDate!.month}/${_returnDate!.day}/${_returnDate!.year}'
                                          : (_pickupDate != null
                                                ? 'Select return'
                                                : 'Select date'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _selectDates,
                              icon: const Icon(Icons.calendar_today, size: 16),
                              label: Text(
                                _pickupDate != null
                                    ? 'Change Rental Dates'
                                    : 'Select Rental Dates',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.orange,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  if (_rentalDays > 0) ...[
                    const Text(
                      'PRICE BREAKDOWN',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDim,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildPriceRow(
                      'Daily Rate',
                      '₱${widget.vehicle.pricePerDay.toStringAsFixed(2)}',
                    ),
                    _buildPriceRow('Duration', '$_rentalDays days'),
                    _buildPriceRow(
                      'Rental Total ($_rentalDays days)',
                      '₱${_totalPrice.toStringAsFixed(2)}',
                      isBold: true,
                    ),
                    const Divider(color: AppTheme.line, height: 16),
                    _buildPriceRow(
                      'Total Amount',
                      '₱${_totalPrice.toStringAsFixed(2)}',
                      isBold: true,
                      valueColor: AppTheme.orangeLight,
                    ),
                    const SizedBox(height: 24),
                  ],

                  ElevatedButton(
                    onPressed: () {
                      if (sessionUser.kycStatus != 'verified') {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              sessionUser.kycStatus == 'pending'
                                  ? '⏳ Your KYC is pending review by admin.'
                                  : '⚠️ Identity Verification Required. Please submit your driver\'s license.',
                            ),
                            backgroundColor: AppTheme.red,
                          ),
                        );
                        return;
                      }
                      if (_rentalDays <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              '📅 Please select rental dates first.',
                            ),
                            backgroundColor: AppTheme.orange,
                          ),
                        );
                        _selectDates();
                        return;
                      }
                      _confirmBooking();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: sessionUser.kycStatus == 'verified'
                          ? AppTheme.orange
                          : AppTheme.darkBg,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: sessionUser.kycStatus != 'verified'
                          ? const BorderSide(color: AppTheme.line)
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      sessionUser.kycStatus != 'verified'
                          ? (sessionUser.kycStatus == 'pending'
                                ? 'KYC Under Review'
                                : 'KYC Verification Required')
                          : (_rentalDays > 0
                                ? 'Book Now (₱${_totalPrice.toStringAsFixed(0)})'
                                : 'Select Rental Dates to Book'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecIcon(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppTheme.orangeLight, size: 24),
          const SizedBox(height: 6),
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                color: isBold ? AppTheme.text : AppTheme.muted,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 14,
              color: valueColor ?? AppTheme.text,
              fontWeight: isBold ? FontWeight.w900 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
