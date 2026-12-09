import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/router/app_router.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/features/auth/data/datasources/auth_api.dart';
import 'package:frontend/features/auth/data/models/auth_model.dart';
import 'package:frontend/features/auth/data/repositories/auth_repository.dart';
import 'package:frontend/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:frontend/features/auth/presentation/bloc/auth_event.dart';
import 'package:frontend/features/auth/presentation/bloc/auth_state.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository(this.authModel) : super(AuthApi(ApiClient()));

  final AuthModel authModel;
  bool profileRequested = false;

  @override
  Future<AuthModel> login(String username, String password) async => authModel;

  @override
  Future<Map<String, dynamic>> getProfile() async {
    profileRequested = true;
    throw Exception('Profile endpoint unavailable');
  }

  @override
  Future<void> register(String username, String password, String role,
      String phone, {double? latitude, double? longitude}) async {}
}

void main() {
  test('sign-up creates the account without logging in', () async {
    final repository = _FakeAuthRepository(
      AuthModel(accessToken: '', refreshToken: '', role: 'worker'),
    );
    final bloc = AuthBloc(repository);
    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        isA<AuthLoading>(),
        isA<AuthRegistered>()
            .having((s) => s.username, 'username', 'newworker')
            .having((s) => s.role, 'role', 'worker'),
      ]),
    );

    bloc.add(RegisterEvent('newworker', 'pw', 'worker', '0911'));
    await expectation;
    await bloc.close();
  });

  testWidgets('login page after sign-up is pre-filled with the new username',
      (tester) async {
    await tester.pumpWidget(BlocProvider(
      create: (_) => AuthBloc(_FakeAuthRepository(
          AuthModel(accessToken: '', refreshToken: '', role: 'customer'))),
      child: const MaterialApp(
        onGenerateRoute: AppRouter.generateRoute,
        home: SizedBox(),
      ),
    ));

    tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/login',
        arguments: {'username': 'newworker', 'role': 'worker'});
    await tester.pumpAndSettle();

    expect(find.text('newworker'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsNothing);
  });

  test('uses the role returned by login without fetching the profile',
      () async {
    final repository = _FakeAuthRepository(
      AuthModel(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        role: 'worker',
      ),
    );
    final bloc = AuthBloc(repository);
    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        isA<AuthLoading>(),
        isA<AuthSuccess>().having((state) => state.role, 'role', 'worker'),
      ]),
    );

    bloc.add(LoginEvent('worker', 'password'));
    await expectation;

    expect(repository.profileRequested, isFalse);
    await bloc.close();
  });
}
