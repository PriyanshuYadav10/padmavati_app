// Smoke test: the app boots to the splash (brand wordmark), then navigates to
// Home, which shows the empty state when there are no contacts.

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:padmavati_bangles/core/providers/app_providers.dart';
import 'package:padmavati_bangles/core/storage/local_storage.dart';
import 'package:padmavati_bangles/features/contacts/data/contact_remote_data_source.dart';
import 'package:padmavati_bangles/features/contacts/data/contact_repository.dart';
import 'package:padmavati_bangles/shared/models/contact.dart';
import 'package:padmavati_bangles/main.dart';

/// Returns no contacts without touching the network, so Home shows empty state.
class _FakeContactRepository extends ContactRepository {
  _FakeContactRepository() : super(ContactRemoteDataSource(Dio()));

  @override
  Future<List<Contact>> getContacts() async => <Contact>[];
}

void main() {
  testWidgets('Boots to splash, then navigates to Home', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await LocalStorage.init();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStorageProvider.overrideWithValue(storage),
          contactRepositoryProvider.overrideWithValue(_FakeContactRepository()),
        ],
        child: const PadmavatiApp(),
      ),
    );
    await tester.pump();

    // Splash brand mark.
    expect(find.text('bangles'), findsOneWidget);

    // Fire the splash timer (2s) + page transition, then let Home settle.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    // Home empty state (fake repo returns no contacts).
    expect(find.text('No contacts yet'), findsOneWidget);
  });
}
