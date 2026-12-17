import '../../../../core/network/api_client.dart';
import '../../../../core/network/endpoints.dart';

class ProfileApi {
  final ApiClient client;

  ProfileApi(this.client);

  Future<Map<String, dynamic>> fetchProfile() async {
    final res = await client.get(Endpoints.profile);
    return res.data;
  }

  /// Saves only the fields given; the server validates them.
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> fields) async {
    final res = await client.put(Endpoints.profile, data: fields);
    return res.data;
  }
}
