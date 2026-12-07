import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tellure_mobile/config/api_client.dart';
import 'package:tellure_mobile/main.dart';

void main() {
  testWidgets('registers, logs in, and opens the customer home page', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await http.runWithClient(
      () async {
        await tester.pumpWidget(const MyApp());
        await tester.pump();
        expect(find.byKey(const ValueKey('splash-screen')), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(find.text('Selamat datang kembali'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('register-tab')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('register-username')),
          'Damar',
        );
        await tester.enterText(
          find.byKey(const ValueKey('register-email')),
          'damar@example.com',
        );
        await tester.enterText(
          find.byKey(const ValueKey('register-phone')),
          '081234567890',
        );
        await tester.enterText(
          find.byKey(const ValueKey('register-password')),
          'rahasia123',
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('register-submit')),
        );
        await tester.tap(find.byKey(const ValueKey('register-submit')));
        await tester.pumpAndSettle();

        expect(
          find.text('Akun berhasil dibuat. Silakan masuk.'),
          findsOneWidget,
        );
        await tester.enterText(
          find.byKey(const ValueKey('login-password')),
          'rahasia123',
        );
        await tester.tap(find.byKey(const ValueKey('login-submit')));
        await tester.pumpAndSettle();

        expect(await ApiService.getToken(), 'token-test');
        expect(find.text('Halo, Damar 👋'), findsOneWidget);

        await tester.tap(find.text('Kandang'));
        await tester.pumpAndSettle();
        expect(find.text('Suite Kucing Deluxe'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('cage-search')),
          'tidak ada',
        );
        await tester.pumpAndSettle();
        expect(find.text('Kandang tidak ditemukan.'), findsOneWidget);
      },
      () => MockClient((request) async {
        if (request.url.path == '/api/auth/register') {
          expect(jsonDecode(request.body), {
            'username': 'Damar',
            'email': 'damar@example.com',
            'phoneNumber': '081234567890',
            'password': 'rahasia123',
          });
          return _response({'success': true, 'data': null}, status: 201);
        }

        if (request.url.path == '/api/auth/login') {
          return _response({
            'success': true,
            'data': {'token': 'token-test'},
          });
        }

        if (request.url.path == '/api/v1/users/me') {
          return _response({
            'success': true,
            'data': {'username': 'Damar'},
          });
        }

        if (request.url.path == '/api/v1/cages') {
          return _response({
            'success': true,
            'data': [
              {
                'id': 4,
                'name': 'Suite Kucing Deluxe',
                'price': 120000,
                'acceptedTypes': '["cat"]',
                'isAvailable': true,
                'imageUrl': '',
              },
            ],
          });
        }

        if (request.url.path == '/api/v1/bookings') {
          return _response({'success': true, 'data': []});
        }

        throw StateError('Unexpected endpoint: ${request.url.path}');
      }),
    );
  });
}

http.Response _response(Map<String, dynamic> body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}
