import '../models/booking_model.dart';
import '../datasources/booking_api.dart';

class BookingRepository {
  final BookingApi api;

  BookingRepository(this.api);

  Future<List<BookingModel>> getBookings() async {
    final data = await api.fetchBookings();
    return data
      .map((e) => BookingModel.fromJson(Map<String, dynamic>.from(e)))
      .toList();
  }

  Future<void> createBooking(int serviceId) => api.createBooking(serviceId);

  Future<BookingModel> updateBooking(int bookingId, String status) async {
    final data = await api.updateBooking(bookingId, status);
    return BookingModel.fromJson(data);
  }

  Future<void> deleteBooking(int bookingId) => api.deleteBooking(bookingId);
}
