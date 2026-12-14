import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/repositories/auth_repository.dart';
import '../../../../core/state/request_status.dart';
import '../../cubit/auth_cubit.dart';
import '../../cubit/auth_state.dart';

class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          AuthCubit(authRepository: context.read<AuthRepository>()),
      child: const _LogoutButtonView(),
    );
  }
}

class _LogoutButtonView extends StatelessWidget {
  const _LogoutButtonView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == RequestStatus.error,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                state.errorMessage ?? 'Could not log out. Please try again.',
              ),
            ),
          );
      },
      builder: (context, state) {
        if (state.isLoading) {
          return const SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        return IconButton(
          tooltip: 'Log out',
          icon: const Icon(Icons.logout),
          onPressed: () => context.read<AuthCubit>().signOut(),
        );
      },
    );
  }
}
