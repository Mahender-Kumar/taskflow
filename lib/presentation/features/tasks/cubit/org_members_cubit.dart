import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../domain/entities/org_member_info.dart';
import '../../../../domain/repositories/org_member_repository.dart';
import '../../auth/cubit/auth_session_cubit.dart';

sealed class OrgMembersState extends Equatable {
  const OrgMembersState();

  @override
  List<Object?> get props => [];
}

class OrgMembersLoading extends OrgMembersState {
  const OrgMembersLoading();
}

class OrgMembersSuccess extends OrgMembersState {
  const OrgMembersSuccess(this.members);

  final List<OrgMemberInfo> members;

  @override
  List<Object?> get props => [members];
}

class OrgMembersError extends OrgMembersState {
  const OrgMembersError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Backs both the assignee picker (Task 05) and the "assignee" filter
/// (Task 04) — org members change rarely, so a single small cubit per
/// screen is enough rather than re-fetching per widget.
class OrgMembersCubit extends Cubit<OrgMembersState> {
  OrgMembersCubit(this._repository, this._authSessionCubit) : super(const OrgMembersLoading()) {
    load();
  }

  final OrgMemberRepository _repository;
  final AuthSessionCubit _authSessionCubit;

  Future<void> load() async {
    emit(const OrgMembersLoading());
    try {
      final session = await _authSessionCubit.ensureValidSession();
      final members = await _repository.getOrgMembers(session.orgId);
      emit(OrgMembersSuccess(members));
    } on AppException catch (e) {
      emit(OrgMembersError(e.message));
    } catch (_) {
      emit(const OrgMembersError('Could not load organization members.'));
    }
  }
}
