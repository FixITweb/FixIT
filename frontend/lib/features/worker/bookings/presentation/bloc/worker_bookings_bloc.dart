import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:frontend/core/error/exceptions.dart';
import 'worker_bookings_event.dart';
import 'worker_bookings_state.dart';
import '../../data/models/worker_booking_model.dart';
import '../../data/repositories/worker_bookings_repository.dart';

class WorkerBookingsBloc extends Bloc<WorkerBookingsEvent, WorkerBookingsState> {
  final WorkerBookingsRepository repository;

  WorkerBookingsBloc(this.repository) : super(WorkerBookingsInitial()) {
    on<LoadWorkerBookings>((event, emit) async {
      // Keep the current list visible during a refresh.
      if (state is! WorkerBookingsLoaded) emit(WorkerBookingsLoading());
      try {
        final bookings = await repository.getWorkerBookings();
        emit(WorkerBookingsLoaded(bookings));
      } catch (e) {
        final current = state;
        if (current is WorkerBookingsLoaded) {
          emit(WorkerBookingsLoaded(current.bookings, message: userMessage(e), isError: true));
        } else {
          emit(WorkerBookingsError(userMessage(e)));
        }
      }
    });

    on<AcceptBooking>((event, emit) => _act(emit, event.bookingId, 'accepted',
        () => repository.acceptBooking(event.bookingId), 'Job accepted. The customer can now see your phone number.'));
    on<RejectBooking>((event, emit) => _act(emit, event.bookingId, 'rejected',
        () => repository.rejectBooking(event.bookingId), 'Job declined'));
    on<CompleteBooking>((event, emit) => _act(emit, event.bookingId, 'completed',
        () => repository.completeBooking(event.bookingId), 'Job marked complete. Nice work!'));
  }

  Future<void> _act(
    Emitter<WorkerBookingsState> emit,
    int id,
    String newStatus,
    Future<dynamic> Function() call,
    String doneMessage,
  ) async {
    final current = state;
    if (current is! WorkerBookingsLoaded) return;
    emit(WorkerBookingsLoaded(current.bookings, busyId: id));
    try {
      await call();
      final updated = <WorkerBookingModel>[
        for (final b in current.bookings) b.id == id ? b.copyWith(status: newStatus) : b,
      ];
      emit(WorkerBookingsLoaded(updated, message: doneMessage));
    } catch (e) {
      emit(WorkerBookingsLoaded(current.bookings, message: userMessage(e), isError: true));
    }
  }
}
