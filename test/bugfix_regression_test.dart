import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:annuur_mobile/core/services/api_client.dart';
import 'package:annuur_mobile/core/theme/app_theme.dart';
import 'package:annuur_mobile/data/models/donation_models.dart';
import 'package:annuur_mobile/data/repositories/donation_repository.dart';
import 'package:annuur_mobile/providers/auth_provider.dart';
import 'package:annuur_mobile/providers/donation_provider.dart';
import 'package:annuur_mobile/providers/transparency_provider.dart';
import 'package:annuur_mobile/ui/screens/auth/login_screen.dart';
import 'package:annuur_mobile/ui/screens/donation/donation_history_tab.dart';
import 'package:annuur_mobile/ui/screens/home/main_scaffold.dart';
import 'package:annuur_mobile/ui/screens/profile/profile_tab.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    ApiClient.onUnauthorized = null;
  });

  testWidgets(
    'Forgot password dialog opens and closes cleanly without controller errors',
    (tester) async {
      final authProvider = AuthProvider();
      addTearDown(authProvider.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
          child: MaterialApp(theme: AppTheme.theme, home: const LoginScreen()),
        ),
      );

      await tester.ensureVisible(find.text('Lupa kata sandi?'));
      await tester.tap(find.text('Lupa kata sandi?'));
      await tester.pumpAndSettle();

      expect(find.text('Pemulihan Kata Sandi'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      // Pump mid-transition frames as well as settled state
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Pemulihan Kata Sandi'), findsNothing);
    },
  );

  testWidgets(
    'ProfileTab renders guest and authenticated menus without ListTile exceptions',
    (tester) async {
      final auth = AuthProvider();
      final donations = DonationProvider();
      addTearDown(auth.dispose);
      addTearDown(donations.dispose);

      // Guest mode
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<DonationProvider>.value(value: donations),
          ],
          child: MaterialApp(theme: AppTheme.theme, home: const ProfileTab()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Ajukan Akun Donatur Tetap'), findsOneWidget);

      // Authenticated mode
      ApiClient.setClient(
        MockClient((request) async {
          if (request.url.path.endsWith('/auth/login')) {
            return http.Response(
              jsonEncode({
                'token': 'valid-token',
                'token_type': 'Bearer',
                'user': {
                  'id': 4,
                  'name': 'DEMO - Donatur Tetap',
                  'email': 'donatur.tetap@annuur.id',
                  'role': 'donatur',
                  'account_status': 'active',
                },
                'donor': {
                  'id': 4,
                  'nama': 'DEMO - Donatur Tetap',
                  'whatsapp': '081234567890',
                  'jenis': 'tetap',
                  'status_verifikasi': 'disetujui',
                },
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
      );
      await auth.login(email: 'donatur.tetap@annuur.id', password: 'password');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Ubah Profil'), findsOneWidget);
      expect(find.text('Ganti Kata Sandi'), findsOneWidget);
    },
  );

  testWidgets(
    'Guest verification status stays pending when jenis is tetap with pending verification and persists across history filters',
    (tester) async {
      final pendingToken = 'a' * 64;
      final successToken = 'b' * 64;

      await DonationRepository.saveLocalGuestDonation(
        DonationModel(
          id: 1,
          kode: 'DON-SUCCESS',
          guestToken: successToken,
          namaDonatur: 'Ipul',
          whatsappDonatur: '6289653743929',
          nominal: '500000.00',
          nominalFormatted: 'Rp 500.000',
          status: 'Berhasil',
          donorJenis: 'biasa',
          donorStatusVerifikasi: 'none',
        ),
      );
      await DonationRepository.saveLocalGuestDonation(
        DonationModel(
          id: 2,
          kode: 'DON-CANCELLED',
          guestToken: pendingToken,
          namaDonatur: 'Ipul',
          whatsappDonatur: '6289653743929',
          nominal: '50000.00',
          nominalFormatted: 'Rp 50.000',
          status: 'Dibatalkan',
          donorJenis: 'tetap',
          donorStatusVerifikasi: 'pending',
        ),
      );

      ApiClient.setClient(
        MockClient((request) async => http.Response('{}', 500)),
      );

      final auth = AuthProvider();
      final donations = DonationProvider();
      addTearDown(auth.dispose);
      addTearDown(donations.dispose);

      await donations.loadSummary();
      await donations.loadDonations(refresh: true);

      // jenis == 'tetap' with status_verifikasi == 'pending' must NOT be approved
      expect(donations.isGuestApprovedPermanent, isFalse);
      expect(donations.isGuestVerificationPending, isTrue);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<DonationProvider>.value(value: donations),
          ],
          child: MaterialApp(
            theme: AppTheme.theme,
            home: const DonationHistoryTab(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Menunggu Verifikasi Pengurus (Donatur Tetap)'),
        findsOneWidget,
      );
      expect(find.text('Diverifikasi sebagai Donatur Tetap'), findsNothing);

      // Apply filter 'Menunggu' (results in empty filtered donations list)
      await donations.setStatusFilter('Menunggu pembayaran');
      await tester.pumpAndSettle();

      // Unfiltered guest identity and pending status must remain intact
      expect(donations.donations, isEmpty);
      expect(donations.latestGuestDonation?.namaDonatur, 'Ipul');
      expect(donations.isGuestVerificationPending, isTrue);
      expect(
        find.text('Menunggu Verifikasi Pengurus (Donatur Tetap)'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Switching tabs in MainScaffold does not re-fetch HomeTab API endpoints',
    (tester) async {
      final calls = <String>[];
      ApiClient.setClient(
        MockClient((request) async {
          calls.add(request.url.path);
          if (request.url.path.endsWith('/references/donation-categories')) {
            return http.Response(jsonEncode({'data': []}), 200);
          }
          if (request.url.path.endsWith('/transparency/summary')) {
            return http.Response(
              jsonEncode({
                'periode': {'bulan': 11, 'tahun': 2026},
                'total_penerimaan': '0.00',
                'total_penerimaan_formatted': 'Rp 0',
                'total_pengeluaran': '0.00',
                'total_pengeluaran_formatted': 'Rp 0',
                'saldo_akhir': '0.00',
                'saldo_akhir_formatted': 'Rp 0',
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/transparency/expenses') ||
              request.url.path.endsWith('/transparency/incomes')) {
            return http.Response(
              jsonEncode({'data': [], 'current_page': 1, 'last_page': 1}),
              200,
            );
          }
          return http.Response(jsonEncode({'message': 'Unauthenticated'}), 401);
        }),
      );

      final auth = AuthProvider();
      final donations = DonationProvider();
      final transparency = TransparencyProvider();
      addTearDown(auth.dispose);
      addTearDown(donations.dispose);
      addTearDown(transparency.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<DonationProvider>.value(value: donations),
            ChangeNotifierProvider<TransparencyProvider>.value(
              value: transparency,
            ),
          ],
          child: MaterialApp(theme: AppTheme.theme, home: const MainScaffold()),
        ),
      );
      await tester.pumpAndSettle();

      final initialCount = calls.length;
      expect(initialCount, greaterThan(0));

      // Switch across all tabs
      await tester.tap(find.text('Transparansi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(calls.length, equals(initialCount));
    },
  );
}
