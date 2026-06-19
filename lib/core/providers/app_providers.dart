import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/vendors/data/vendor_remote_data_source.dart';
import '../../features/vendors/data/vendor_repository.dart';
import '../network/dio_client.dart';
import '../storage/local_storage.dart';

/// Overridden in main() with the initialised instance.
final localStorageProvider = Provider<LocalStorage>((ref) {
  throw UnimplementedError('localStorageProvider must be overridden in main()');
});

final dioProvider = Provider<Dio>((ref) => DioClient.create());

final vendorRepositoryProvider = Provider<VendorRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return VendorRepository(VendorRemoteDataSource(dio));
});
