import 'package:orange_crush_mobile/data/models/models.dart';

abstract class CarState {}

class CarInitial extends CarState {}

class CarLoading extends CarState {}

class CarLoaded extends CarState {
  final List<Vehicle> vehicles;
  CarLoaded(this.vehicles);
}

class CarError extends CarState {
  final String message;
  CarError(this.message);
}
