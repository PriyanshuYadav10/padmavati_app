import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';

/// Raw HTTP access for vendors. Returns decoded JSON maps/lists; mapping to
/// domain models happens in the repository.
class VendorRemoteDataSource {
  VendorRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<dynamic>> getAll() async {
    final res = await _dio.get(ApiConstants.vendors);
    return (res.data['data'] as List?) ?? const [];
  }

  Future<List<dynamic>> search(String query) async {
    final res = await _dio.get(
      ApiConstants.vendorSearch,
      queryParameters: {'q': query},
    );
    return (res.data['data'] as List?) ?? const [];
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async {
    final res = await _dio.post(ApiConstants.vendors, data: body);
    return res.data['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> update(String id, Map<String, dynamic> body) async {
    final res = await _dio.put('${ApiConstants.vendors}/$id', data: body);
    return res.data['data'] as Map<String, dynamic>;
  }

  Future<void> delete(String id) async {
    await _dio.delete('${ApiConstants.vendors}/$id');
  }
}
