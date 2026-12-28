part of 'account_cubit.dart';

sealed class AccountState {}

final class AccountInitial extends AccountState {}

final class AccountLoading extends AccountState {}

final class AccountSigningOut extends AccountState {
  final UserEntity? user;

  AccountSigningOut({required this.user});
}

final class AccountLoaded extends AccountState {
  final UserEntity user;

  AccountLoaded({required this.user});
}

final class AccountFailure extends AccountState {
  final String errorMessage;

  AccountFailure({required this.errorMessage});
}

final class AccountSignedOut extends AccountState {}
