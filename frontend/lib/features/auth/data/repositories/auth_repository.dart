import '../datasources/auth_api.dart';
import '../models/auth_model.dart';

class AuthRepository {
  final AuthApi api;

  AuthRepository(this.api);

  //LOGIN
  Future<AuthModel> login(String username, String password) async {
    final data = await api.login(username, password);
    return AuthModel.fromJson(data);
  }

  //REGISTER: creates the account only; the user logs in afterwards.
  Future<void> register(
    String username,
    String password,
    String role,
    String phone, {
    double? latitude,
    double? longitude,
  }) async {
    await api.register(
      username,
      password,
      role,
      phone,
      latitude: latitude,
      longitude: longitude,
    );
  }

  // PROFILE
  Future<Map<String, dynamic>> getProfile() => api.getProfile();

  Future<void> updateLocation(double latitude, double longitude) =>
      api.updateProfileLocation(latitude: latitude, longitude: longitude);
}
