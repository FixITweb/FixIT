import '../../../../core/network/api_client.dart';
import '../../../../core/network/endpoints.dart';
import '../models/service_model.dart';

class ServiceApi {
  final ApiClient client;

  ServiceApi(this.client);

  Future<List<ServiceModel>> fetchServices({
    String? search,
    String? category,
    double? minPrice,
    double? maxPrice,
    double? rating,
    double? lat,
    double? lng,
    double? radius,
    String? date,
    String? sort,
  }) async {
    final queryParams = {
      if (search != null) "search": search,
      if (category != null) "category": category,
      if (minPrice != null) "min_price": minPrice,
      if (maxPrice != null) "max_price": maxPrice,
      if (rating != null) "rating": rating,
      if (lat != null) "lat": lat,
      if (lng != null) "lng": lng,
      if (radius != null) "radius": radius,
      if (date != null) "date": date,
      if (sort != null) "sort": sort,
    };

    final res = await client.get(
      Endpoints.services,
      queryParameters: queryParams,
    );

    final List data = res.data;

    return data.map((e) => ServiceModel.fromJson(e)).toList();
  }

  Future<List<ServiceModel>> fetchMyServices() async {
    final res = await client.get(Endpoints.myServices);
    final List data = res.data;
    return data.map((e) => ServiceModel.fromJson(e)).toList();
  }

  //  FETCH CATEGORIES
  Future<List<String>> fetchCategories() async {
    final res = await client.get(
      Endpoints.categories,
      receiveTimeout: const Duration(seconds: 120),
    );
    final List data = res.data;
    return data.map((e) => e.toString()).toList();
  }

  //  CREATE SERVICE
  Future<void> createService({
    required String title,
    required String description,
    required String category,
    required double price,
    required double latitude,
    required double longitude,
  }) async {
    await client.post(
      Endpoints.services,
      data: {
        "title": title,
        "description": description,
        "category": category,
        "price": price,
        "latitude": latitude,
        "longitude": longitude,
      },
    );
  }

  // UPDATE SERVICE
  Future<void> updateService({
    required int id,
    required String title,
    required String description,
    required String category,
    required double price,
    required double latitude,
    required double longitude,
  }) async {
    await client.put(
      'services/$id/',
      data: {
        "title": title,
        "description": description,
        "category": category,
        "price": price,
        "latitude": latitude,
        "longitude": longitude,
      },
    );
  }

  // DELETE SERVICE
  Future<void> deleteService(int id) async {
    await client.delete('services/$id/');
  }
}
