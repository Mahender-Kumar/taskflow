import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../domain/entities/auth_session.dart';
import '../../../../domain/repositories/auth_repository.dart';
import 'auth_session_cubit.dart';

sealed class RegisterState extends Equatable {
  const RegisterState();

  @override
  List<Object?> get props => [];
}

class RegisterInitial extends RegisterState {
  const RegisterInitial();
}

class RegisterLoading extends RegisterState {
  const RegisterLoading();
}

class RegisterSuccess extends RegisterState {
  const RegisterSuccess(this.session);

  final AuthSession session;

  @override
  List<Object?> get props => [session];
}

class RegisterFailure extends RegisterState {
  const RegisterFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit(this._authRepository, this._authSessionCubit) : super(const RegisterInitial());

  final AuthRepository _authRepository;
  final AuthSessionCubit _authSessionCubit;

  Future<void> submit({
    required String name,
    required String email,
    required String password,
  }) async {
    emit(const RegisterLoading());
    try {
      final session = await _authRepository.register(name: name, email: email, password: password);
      _authSessionCubit.setSession(session);
      emit(RegisterSuccess(session));
    } on AppException catch (e) {
      emit(RegisterFailure(e.message));
    } catch (_) {
      emit(const RegisterFailure('Something went wrong. Please try again.'));
    }
  }
}
