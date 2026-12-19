import '../../../../../core/network/api_client.dart';

class JobRequestApi {
  final ApiClient client;
  JobRequestApi(this.client);

  Future<Map<String, dynamic>> createJobRequest({
    required String title,
    required String description,
    required String category,
    required double latitude,
    required double longitude,
    double? budget,
  }) async {
    final response = await client.post('requests/', data: {
      'title': title,
      'description': description,
      'category': category,
      'latitude': latitude,
      'longitude': longitude,
      // The server requires budget; 0 means "no budget" and is hidden in the list.
      'budget': budget ?? 0,
    });
    return response.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getJobRequests() async {
    final response = await client.get('requests/');
    return response.data as List<dynamic>;
  }

  Future<void> deleteJobRequest(int id) async {
    await client.delete('requests/$id/');
  }
}
