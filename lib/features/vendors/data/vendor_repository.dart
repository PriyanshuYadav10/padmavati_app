import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../shared/models/vendor.dart';
import 'vendor_remote_data_source.dart';

/// Maps raw data to [Vendor] models and converts network errors into
/// [ApiException]s, keeping the rest of the app HTTP-agnostic.
class VendorRepository {
  VendorRepository(this._remote);

  final VendorRemoteDataSource _remote;

  Future<List<Vendor>> getVendors() async {
    try {
      final data = await _remote.getAll();
      return data.map((e) => Vendor.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<Vendor>> searchVendors(String query) async {
    try {
      final data = await _remote.search(query);
      return data.map((e) => Vendor.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Vendor> createVendor(Vendor vendor) async {
    try {
      final data = await _remote.create(vendor.toRequestBody());
      return Vendor.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Vendor> updateVendor(String id, Vendor vendor) async {
    try {
      final data = await _remote.update(id, vendor.toRequestBody());
      return Vendor.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteVendor(String id) async {
    try {
      await _remote.delete(id);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
