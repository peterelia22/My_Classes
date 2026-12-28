import 'package:bloc/bloc.dart';
import 'package:my_classes/features/auth/login/domain/entities/user_entity.dart';
import 'package:my_classes/features/auth/login/domain/repos/auth_repo.dart';

part 'account_state.dart';

class AccountCubit extends Cubit<AccountState> {
  AccountCubit(this.authRepo) : super(AccountInitial());

  final AuthRepo authRepo;
  UserEntity? currentUser;

  Future<void> loadAccount() async {
    emit(AccountLoading());
    final result = await authRepo.getCurrentUser();
    result.fold(
      (failure) => emit(AccountFailure(errorMessage: failure.message)),
      (user) {
        if (user == null) {
          emit(AccountFailure(errorMessage: 'لا يوجد مستخدم مسجل الدخول'));
          return;
        }
        currentUser = user;
        emit(AccountLoaded(user: user));
      },
    );
  }

  Future<void> signOut() async {
    emit(AccountSigningOut(user: currentUser));
    final result = await authRepo.signOut();
    result.fold(
      (failure) => emit(AccountFailure(errorMessage: failure.message)),
      (_) => emit(AccountSignedOut()),
    );
  }
}
