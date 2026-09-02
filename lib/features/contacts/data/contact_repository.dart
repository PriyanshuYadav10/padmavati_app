import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../shared/models/contact.dart';
import 'contact_remote_data_source.dart';

/// Maps raw data to [Contact] models and converts network errors into
/// [ApiException]s, keeping the rest of the app HTTP-agnostic.
class ContactRepository {
  ContactRepository(this._remote);

  final ContactRemoteDataSource _remote;

  Future<List<Contact>> getContacts() async {
    try {
      final data = await _remote.getAll();
      return data.map((e) => Contact.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<Contact>> searchContacts(String query) async {
    try {
      final data = await _remote.search(query);
      return data.map((e) => Contact.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Contact> createContact(Contact contact) async {
    try {
      final data = await _remote.create(contact.toRequestBody());
      return Contact.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Contact> updateContact(String id, Contact contact) async {
    try {
      final data = await _remote.update(id, contact.toRequestBody());
      return Contact.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteContact(String id) async {
    try {
      await _remote.delete(id);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
