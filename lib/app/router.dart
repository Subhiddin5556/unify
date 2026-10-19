import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/session.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/shell/student_shell.dart';
import 'providers.dart';

abstract final class Routes {
  static const String home = '/';
  static const String signIn = '/sign-in';
}

/// Rebuilds the router when the session changes — on a fresh launch, when a
/// student signs in or out, and when the portal stops accepting this device.
class _SessionRefresh extends ChangeNotifier {
  _SessionRefresh(Ref ref) {
    ref.listen<AsyncValue<Session>>(
      sessionProvider,
      (_, _) => notifyListeners(),
    );
  }
}

final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  final _SessionRefresh refresh = _SessionRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    // Two screens and one question: is anybody signed in. There used to be a
    // notifications explainer between them, which made "has seen the
    // explainer" a third state the router had to carry; Android's own prompt
    // at the end of signing in does the same job and leaves nothing to track.
    redirect: (BuildContext context, GoRouterState state) {
      final AsyncValue<Session> session = ref.read(sessionProvider);
      if (session.isLoading) {
        return null;
      }
      final bool signedIn = session.value?.isSignedIn ?? false;
      final String at = state.matchedLocation;
      final bool signingIn = at.startsWith(Routes.signIn);

      if (!signedIn && !signingIn) {
        return Routes.signIn;
      }
      // Already signed in and sitting on the sign-in screen: that only happens
      // after the portal expired a session and the app signed back in behind
      // the student, and leaving them looking at a form they do not need to
      // fill in would be its own small insult.
      if (signedIn && at == Routes.signIn) {
        return Routes.home;
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: Routes.home,
        builder: (BuildContext context, GoRouterState state) =>
            StudentShell(onSignedOut: () => context.go(Routes.signIn)),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (BuildContext context, GoRouterState state) =>
            SignInScreen(onSignedIn: () => context.go(Routes.home)),
      ),
    ],
  );
});
