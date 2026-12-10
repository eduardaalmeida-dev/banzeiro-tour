import 'dart:convert';

import 'package:banzeiro_tour/core/services/api_service.dart';
import 'package:banzeiro_tour/core/services/auth_session.dart';
import 'package:banzeiro_tour/data/repositories/locality_repository.dart';
import 'package:banzeiro_tour/presentation/auth/views/login_view.dart';
import 'package:banzeiro_tour/presentation/auth/views/registration_view.dart';
import 'package:banzeiro_tour/presentation/provider/views/guide_panel_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() async => LocalityRepository.bundled.initialize());
  testWidgets('opens the registration flow from login', (tester) async {
    await tester.pumpWidget(
      _loginApp(
        ApiService(client: MockClient((_) async => _successResponse())),
      ),
    );

    await tester.tap(find.byKey(const Key('login-register')));
    await tester.pumpAndSettle();

    expect(find.byType(RegistrationView), findsOneWidget);
  });

  testWidgets('shows a welcome message after a successful login', (
    tester,
  ) async {
    await tester.pumpWidget(
      _loginApp(
        ApiService(client: MockClient((_) async => _successResponse())),
      ),
    );

    await _submitLogin(tester);

    expect(find.text('Bem-vindo, Maria!'), findsOneWidget);
  });

  testWidgets('opens the matching panel when login includes a profile', (
    tester,
  ) async {
    final storage = _MemoryStorage();
    await tester.pumpWidget(
      _loginApp(
        ApiService(
          client: MockClient(
            (_) async => _successResponse(profileType: 'guia'),
          ),
        ),
        session: AuthSession(storage: storage),
      ),
    );

    await _submitLogin(tester);

    expect(find.byType(GuidePanelPage), findsOneWidget);
    expect(storage.values['banzeiro_auth_token'], 'token-value');
  });

  testWidgets('shows an invalid credentials message for HTTP 401', (
    tester,
  ) async {
    await tester.pumpWidget(
      _loginApp(
        ApiService(client: MockClient((_) async => http.Response('{}', 401))),
      ),
    );

    await _submitLogin(tester);

    expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
  });

  testWidgets('shows a connection message when the server is unreachable', (
    tester,
  ) async {
    await tester.pumpWidget(
      _loginApp(
        ApiService(
          client: MockClient((_) async {
            throw http.ClientException('Network unavailable');
          }),
        ),
      ),
    );

    await _submitLogin(tester);

    expect(
      find.text('Não foi possível conectar ao servidor. Tente novamente.'),
      findsOneWidget,
    );
  });

  testWidgets('shows a service failure message for non-auth API errors', (
    tester,
  ) async {
    await tester.pumpWidget(
      _loginApp(
        ApiService(client: MockClient((_) async => http.Response('{}', 422))),
      ),
    );

    await _submitLogin(tester);

    expect(
      find.text('Não foi possível concluir o login. Tente novamente.'),
      findsOneWidget,
    );
  });
}

Widget _loginApp(ApiService apiService, {AuthSession? session}) {
  return MaterialApp(
    home: LoginView(
      apiService: apiService,
      session: session ?? AuthSession(storage: _MemoryStorage()),
    ),
  );
}

Future<void> _submitLogin(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('login-email')),
    'maria@example.com',
  );
  await tester.enterText(find.byKey(const Key('login-password')), 'secret');
  await tester.tap(find.byKey(const Key('login-submit')));
  await tester.pumpAndSettle();
}

http.Response _successResponse({String? profileType}) {
  final user = <String, dynamic>{
    'id': 1,
    'name': 'Maria',
    'email': 'maria@example.com',
  };

  if (profileType != null) {
    user['profile_type'] = profileType;
  }

  return http.Response(jsonEncode({'user': user, 'token': 'token-value'}), 200);
}

class _MemoryStorage implements KeyValueStorage {
  final values = <String, String>{};

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write({required String key, required String value}) async {
    values[key] = value;
  }
}
