import 'package:orange_crush_mobile/data/models/models.dart';

abstract class DashboardState {}

class DashboardInitial extends DashboardState {}

class DashboardLoading extends DashboardState {}

class DashboardLoaded extends DashboardState {
  final Map<String, dynamic> stats;
  final List<Booking> recentBookings;
  final List<Vehicle> recommendedVehicles;

  DashboardLoaded({
    required this.stats,
    required this.recentBookings,
    required this.recommendedVehicles,
  });
}

class DashboardError extends DashboardState {
  final String message;
  DashboardError(this.message);
}
