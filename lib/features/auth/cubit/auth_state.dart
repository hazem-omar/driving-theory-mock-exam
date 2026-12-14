import '../../../core/models/app_user.dart';
import '../../../core/state/request_status.dart';

class AuthState {
  final RequestStatus status;
  final AppUser? user;
  final String? errorMessage;

  const AuthState({
    this.status = RequestStatus.initial,
    this.user,
    this.errorMessage,
  });

  const AuthState.loading() : this(status: RequestStatus.loading);

  const AuthState.success({AppUser? user})
    : this(status: RequestStatus.success, user: user);

  const AuthState.failure(String message)
    : this(status: RequestStatus.error, errorMessage: message);

  bool get isLoading => status == RequestStatus.loading;
}
