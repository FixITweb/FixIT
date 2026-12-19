import '../../data/models/worker_booking_model.dart';

abstract class WorkerBookingsState {}

class WorkerBookingsInitial extends WorkerBookingsState {}

class WorkerBookingsLoading extends WorkerBookingsState {}

/// The job list. [message] is a one-off toast for the last action
/// ([isError] when it failed); the list stays on screen either way.
class WorkerBookingsLoaded extends WorkerBookingsState {
  final List<WorkerBookingModel> bookings;
  final String? message;
  final bool isError;
  final int? busyId;
  WorkerBookingsLoaded(this.bookings, {this.message, this.isError = false, this.busyId});
}

class WorkerBookingsError extends WorkerBookingsState {
  final String message;
  WorkerBookingsError(this.message);
}
