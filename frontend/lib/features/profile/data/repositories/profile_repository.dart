import '../models/profile_model.dart';
import '../datasources/profile_api.dart';

class ProfileRepository {
  final ProfileApi api;

  ProfileRepository(this.api);

  Future<ProfileModel> getProfile() async {
    final data = await api.fetchProfile();
    return ProfileModel.fromJson(data);
  }

  Future<ProfileModel> updateProfile(Map<String, dynamic> fields) async {
    final data = await api.updateProfile(fields);
    return ProfileModel.fromJson(data);
  }
}
