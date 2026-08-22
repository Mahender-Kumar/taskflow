import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/di/injector.dart';
import 'package:taskflow/domain/repositories/auth_repository.dart';
import 'package:taskflow/presentation/features/auth/cubit/auth_session_cubit.dart';
import 'package:taskflow/presentation/features/auth/login_screen.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository authRepository;

  setUp(() async {
    authRepository = _MockAuthRepository();
    await sl.reset();
    sl.registerSingleton<AuthRepository>(authRepository);
    sl.registerSingleton<AuthSessionCubit>(AuthSessionCubit(authRepository));
  });

  tearDown(() => sl.reset());

  Future<void> pumpLoginScreen(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
  }

  testWidgets('shows required-field errors and never calls the repository when submitted empty', (tester) async {
    await pumpLoginScreen(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);
    verifyNever(() => authRepository.login(email: any(named: 'email'), password: any(named: 'password')));
  });

  testWidgets('shows an invalid-email error for a malformed address', (tester) async {
    await pumpLoginScreen(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'not-an-email');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'Password123!');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    verifyNever(() => authRepository.login(email: any(named: 'email'), password: any(named: 'password')));
  });

  testWidgets('submits valid input to the repository with no validation errors shown', (tester) async {
    when(() => authRepository.login(email: 'ava.admin@nimbusdigital.test', password: 'Password123!'))
        .thenAnswer((_) async => throw StateError('unused in this test'));

    await pumpLoginScreen(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ava.admin@nimbusdigital.test');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'Password123!');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pump();

    expect(find.text('Email is required.'), findsNothing);
    expect(find.text('Enter a valid email address.'), findsNothing);
    verify(() => authRepository.login(email: 'ava.admin@nimbusdigital.test', password: 'Password123!')).called(1);
  });
}
