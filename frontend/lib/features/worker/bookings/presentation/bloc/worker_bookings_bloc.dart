import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:frontend/core/error/exceptions.dart';
import 'worker_bookings_event.dart';
import 'worker_bookings_state.dart';
import '../../data/repositories/worker_bookings_repository.dart';

class WorkerBookingsBloc extends Bloc<WorkerBookingsEvent, WorkerBookingsState> {
  final WorkerBookingsRepository repository;

  WorkerBookingsBloc(this.repository) : super(WorkerBookingsInitial()) {
    on<LoadWorkerBookings>((event, emit) async {
      emit(WorkerBookingsLoading());
      try {
        final bookings = await repository.getWorkerBookings();
        emit(WorkerBookingsLoaded(bookings));
      } catch (e) {
        emit(WorkerBookingsError(userMessage(e)));
      }
    });

    on<AcceptBooking>((event, emit) async {
      try {
        await repository.acceptBooking(event.bookingId);
        emit(WorkerBookingUpdated('Booking accepted successfully!'));
        add(LoadWorkerBookings());
      } catch (e) {
        emit(WorkerBookingsError(userMessage(e)));
      }
    });

    on<RejectBooking>((event, emit) async {
      try {
        await repository.rejectBooking(event.bookingId);
        emit(WorkerBookingUpdated('Booking rejected'));
        add(LoadWorkerBookings());
      } catch (e) {
        emit(WorkerBookingsError(userMessage(e)));
      }
    });

    on<CompleteBooking>((event, emit) async {
      try {
        await repository.completeBooking(event.bookingId);
        emit(WorkerBookingUpdated('Booking marked as completed!'));
        add(LoadWorkerBookings());
      } catch (e) {
        emit(WorkerBookingsError(userMessage(e)));
      }
    });
  }
}