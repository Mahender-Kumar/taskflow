import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../domain/entities/auth_session.dart';
import '../../../../domain/repositories/auth_repository.dart';
import 'auth_session_cubit.dart';

sealed class LoginState extends Equatable {
  const LoginState();

  @override
  List<Object?> get props => [];
}

class LoginInitial extends LoginState {
  const LoginInitial();
}

class LoginLoading extends LoginState {
  const LoginLoading();
}

class LoginSuccess extends LoginState {
  const LoginSuccess(this.session);

  final AuthSession session;

  @override
  List<Object?> get props => [session];
}

class LoginFailure extends LoginState {
  const LoginFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._authRepository, this._authSessionCubit) : super(const LoginInitial());

  final AuthRepository _authRepository;
  final AuthSessionCubit _authSessionCubit;

  Future<void> submit({required String email, required String password}) async {
    emit(const LoginLoading());
    try {
      final session = await _authRepository.login(email: email, password: password);
      _authSessionCubit.setSession(session);
      emit(LoginSuccess(session));
    } on AppException catch (e) {
      emit(LoginFailure(e.message));
    } catch (_) {
      emit(const LoginFailure('Something went wrong. Please try again.'));
    }
  }
}
