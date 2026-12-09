import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/exceptions.dart';
import 'booking_event.dart';
import 'booking_state.dart';
import '../../data/repositories/booking_repository.dart';

class BookingBloc extends Bloc<BookingEvent, BookingState> {
  final BookingRepository repo;

  BookingBloc(this.repo) : super(BookingInitial()) {
    on<LoadBookings>((event, emit) async {
      emit(BookingLoading());
      try {
        final bookings = await repo.getBookings();
        emit(BookingLoaded(bookings));
      } catch (e) {
        emit(BookingError(userMessage(e)));
      }
    });

    on<CreateBooking>((event, emit) async {
      emit(BookingLoading());
      try {
        await repo.createBooking(event.serviceId);
        emit(BookingCreated());
        add(LoadBookings()); // Refresh the list
      } catch (e) {
        emit(BookingError(userMessage(e)));
      }
    });

    on<UpdateBooking>((event, emit) async {
      emit(BookingLoading());
      try {
        final booking = await repo.updateBooking(event.bookingId, event.status);
        emit(BookingUpdated(booking));
      } catch (e) {
        emit(BookingError(userMessage(e)));
      }
    });

    on<DeleteBooking>((event, emit) async {
      try {
        await repo.deleteBooking(event.bookingId);
        add(LoadBookings());
      } catch (e) {
        emit(BookingError(userMessage(e)));
      }
    });
  }
}
