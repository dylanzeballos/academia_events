part of 'auth_callback_page.dart';

class _AuthStateNotifier extends ChangeNotifier {
  _AuthStateNotifier(Ref ref) {
    // Filtro para ignorar tokenRefreshed y errores transitorios evitando el error 429
    ref.listen(authStateProvider, (prev, next) {
      if (next.hasError) return;

      final event = next.value?.event;
      if (event == sb.AuthChangeEvent.signedIn ||
          event == sb.AuthChangeEvent.signedOut ||
          event == sb.AuthChangeEvent.userUpdated ||
          event == sb.AuthChangeEvent.passwordRecovery) {
        notifyListeners();
      }
    });

    ref.listen(currentUserRoleProvider, (prev, next) {
      if (prev?.asData?.value != next.asData?.value) {
        notifyListeners();
      }
    });

    ref.listen(layoutModeProvider, (prev, next) {
      if (prev != next) {
        notifyListeners();
      }
    });
  }
}

class _AuthCallbackPage extends ConsumerWidget {
  const _AuthCallbackPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authStateProvider, (prev, next) {
      next.whenData((state) {
        if (state.event == sb.AuthChangeEvent.signedIn ||
            state.event == sb.AuthChangeEvent.tokenRefreshed) {
          final mode = ref.read(effectiveLayoutModeProvider);
          context.go(
            mode == AppLayoutMode.academy
                ? AppRoutes.academyDashboard
                : AppRoutes.studentHome,
          );
        }
      });
    });

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }
}
