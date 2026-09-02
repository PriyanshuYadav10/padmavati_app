import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';

/// Raw HTTP access for contacts. Returns decoded JSON maps/lists; mapping to
/// domain models happens in the repository.
class ContactRemoteDataSource {
  ContactRemoteDataSource(this._dio);

  final Dio _dio;

  /// The endpoint is paginated (50 per page by default), so walk every page:
  /// the home screen searches and filters client-side and needs the full list.
  /// An explicit sort keeps the ordering stable across page boundaries.
  Future<List<dynamic>> getAll({int pageSize = 200}) async {
    final all = <dynamic>[];
    var page = 1;
    while (true) {  
      final res = await _dio.get(
        ApiConstants.contacts,
        queryParameters: {'page': page, 'limit': pageSize, 'sort': '-createdAt'},
      );
      final items = (res.data['data'] as List?) ?? const [];
      all.addAll(items);
      final pages = ((res.data['meta'] as Map?)?['pages'] as num?)?.toInt() ?? 1;
      if (items.isEmpty || page >= pages) break;
      page++;
    }
    return all;
  }

  Future<List<dynamic>> search(String query) async {
    final res = await _dio.get(
      ApiConstants.contactSearch,
      queryParameters: {'q': query},
    );
    return (res.data['data'] as List?) ?? const [];
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async {
    final res = await _dio.post(ApiConstants.contacts, data: body);
    return res.data['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> update(String id, Map<String, dynamic> body) async {
    final res = await _dio.put('${ApiConstants.contacts}/$id', data: body);
    return res.data['data'] as Map<String, dynamic>;
  }

  Future<void> delete(String id) async {
    await _dio.delete('${ApiConstants.contacts}/$id');
  }
}
