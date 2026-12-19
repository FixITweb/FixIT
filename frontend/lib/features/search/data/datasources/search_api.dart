import '../../../../core/network/api_client.dart';

class SearchApi {
  final ApiClient client;

  SearchApi(this.client);

  Future<Map<String, dynamic>> search(String query) async {
    // queryParameters URL-encodes the text, so "AC & fan" stays one query.
    final res = await client.get('search/', queryParameters: {'q': query});
    return res.data;
  }

  /// Categories that technicians actually offer right now.
  Future<List<String>> categories() async {
    final res = await client.get('categories/');
    final data = res.data;
    return data is List ? data.map((e) => e.toString()).toList() : <String>[];
  }
}
