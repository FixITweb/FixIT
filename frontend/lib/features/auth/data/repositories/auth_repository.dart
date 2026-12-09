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

  //REGISTER
  Future<AuthModel> register(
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

    // auto login
    final loginData = await api.login(username, password);

    return AuthModel.fromJson(loginData);
  }

  // PROFILE
  Future<Map<String, dynamic>> getProfile() => api.getProfile();

  Future<void> updateLocation(double latitude, double longitude) =>
      api.updateProfileLocation(latitude: latitude, longitude: longitude);

  // FORGOT PASSWORD
  Future<String> forgotPassword(String email) async {
    final data = await api.forgotPassword(email);
    return data['message'] ?? 'Reset link sent successfully';
  }
}
