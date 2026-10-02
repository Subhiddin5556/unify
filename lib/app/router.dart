import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/session.dart';
import '../domain/models.dart';
import '../features/gallery/design_gallery.dart';
import '../features/onboarding/notifications_intro_screen.dart';
import '../features/onboarding/subgroup_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/shell/student_shell.dart';
import 'config.dart';
import 'providers.dart';

abstract final class Routes {
  static const String home = '/';
  static const String welcome = '/welcome';
  static const String subgroup = '/welcome/subgroup';
  static const String notifications = '/welcome/notifications';
  static const String gallery = '/gallery';
}

/// Rebuilds the router when the session changes — on a fresh launch, and when a
/// student leaves their course.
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
    // Onboarding steps navigate explicitly, because "has seen the notifications
    // explainer" is a step in a flow, not a fact about the session. The redirect
    // only guards the one thing the session does know: whether a course has been
    // joined at all.
    redirect: (BuildContext context, GoRouterState state) {
      final AsyncValue<Session> session = ref.read(sessionProvider);
      if (session.isLoading) {
        return null;
      }
      final bool joined = session.value?.hasJoined ?? false;
      final bool inOnboarding = state.matchedLocation.startsWith(
        Routes.welcome,
      );

      if (!joined && !inOnboarding && state.matchedLocation != Routes.gallery) {
        return Routes.welcome;
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: Routes.home,
        builder: (BuildContext context, GoRouterState state) => StudentShell(
          onLeftCourse: () => context.go(Routes.welcome),
          onOpenGallery: UnifyConfig.demo
              ? () => context.push(Routes.gallery)
              : null,
        ),
      ),
      GoRoute(
        path: Routes.welcome,
        builder: (BuildContext context, GoRouterState state) => WelcomeScreen(
          onJoined: (Course course) => context.go(
            course.hasSubgroups ? Routes.subgroup : Routes.notifications,
          ),
          // Phase 4 opens the admin panel here.
          onAdminUnlocked: () => context.go(Routes.home),
        ),
        routes: <RouteBase>[
          GoRoute(
            path: 'subgroup',
            builder: (BuildContext context, GoRouterState state) =>
                SubgroupScreen(onDone: () => context.go(Routes.notifications)),
          ),
          GoRoute(
            path: 'notifications',
            builder: (BuildContext context, GoRouterState state) =>
                NotificationsIntroScreen(
                  // Phase 5 asks Android for the permission here.
                  onAllow: () => context.go(Routes.home),
                  onSkip: () => context.go(Routes.home),
                ),
          ),
        ],
      ),
      GoRoute(
        path: Routes.gallery,
        builder: (BuildContext context, GoRouterState state) =>
            const DesignGallery(),
      ),
    ],
  );
});
