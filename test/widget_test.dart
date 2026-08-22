import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/domain/repositories/auth_repository.dart';
import 'package:taskflow/presentation/features/auth/cubit/auth_session_cubit.dart';
import 'package:taskflow/presentation/features/splash/splash_screen.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  testWidgets('SplashScreen renders the brand and triggers a session check', (tester) async {
    final authRepository = _MockAuthRepository();
    when(() => authRepository.restoreSession()).thenAnswer(
      (_) => Future.delayed(const Duration(milliseconds: 10), () => null),
    );

    await tester.pumpWidget(MaterialApp(
      home: BlocProvider(
        create: (_) => AuthSessionCubit(authRepository),
        child: const SplashScreen(),
      ),
    ));

    expect(find.text('TaskFlow'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Uses a bounded pump rather than pumpAndSettle: the CircularProgressIndicator
    // animates indefinitely, which would otherwise make pumpAndSettle time out.
    await tester.pump(const Duration(milliseconds: 20));
    verify(() => authRepository.restoreSession()).called(1);
  });
}
