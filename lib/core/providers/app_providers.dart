import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/contacts/data/contact_remote_data_source.dart';
import '../../features/contacts/data/contact_repository.dart';
import '../../features/whatsapp/data/wa_remote_data_source.dart';
import '../../features/whatsapp/data/wa_repository.dart';
import '../network/dio_client.dart';
import '../storage/local_storage.dart';

/// Overridden in main() with the initialised instance.
final localStorageProvider = Provider<LocalStorage>((ref) {
  throw UnimplementedError('localStorageProvider must be overridden in main()');
});

final dioProvider = Provider<Dio>((ref) => DioClient.create());

final contactRepositoryProvider = Provider<ContactRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return ContactRepository(ContactRemoteDataSource(dio));
});

final waRepositoryProvider = Provider<WaRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return WaRepository(WaRemoteDataSource(dio));
});
