import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/session.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/shell/student_shell.dart';
import '../features/update/update_blocked_screen.dart';
import 'providers.dart';

abstract final class Routes {
  static const String home = '/';
  static const String signIn = '/sign-in';

  /// The dead end an out-of-date build is held at. See
  /// [UpdateBlockedScreen] — only the portal can put anybody here.
  static const String update = '/update';

  /// Today, opened deliberately.
  ///
  /// Where both home screen widgets land. It exists so that a tap on a widget
  /// has a destination written down somewhere rather than being "whatever the
  /// app was last looking at" — see `WidgetLaunchUri`, which is the other half
  /// of it.
  static const String scheduleToday = '/schedule/today';
}

/// Rebuilds the router when the session changes — on a fresh launch, when a
/// student signs in or out, and when the portal stops accepting this device.
class _SessionRefresh extends ChangeNotifier {
  _SessionRefresh(Ref ref) {
    ref.listen<AsyncValue<Session>>(
      sessionProvider,
      (_, _) => notifyListeners(),
    );
    // And when a sync brings back a floor under the app. Without this the
    // redirect below would not run again until something else moved, so a
    // build that went out of date mid-session would stay in.
    ref.listen<AsyncValue<AppUpdate>>(
      appUpdateProvider,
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
    // Three screens and one question: is anybody signed in. There used to be a
    // notifications explainer between them, which made "has seen the
    // explainer" a third state the router had to carry; Android's own prompt
    // at the end of signing in does the same job and leaves nothing to track.
    redirect: (BuildContext context, GoRouterState state) {
      // Before anything else, including the question of who is signed in: a
      // build the portal has locked out must not reach a timetable, and it
      // must not reach the sign-in form either — signing in would only sync
      // and arrive back here.
      //
      // `isLoading` is not checked on purpose. The answer is read from a value
      // already on disk, and while it is still loading there is no verdict, so
      // the gate stays open: the one thing this must never do is hold a
      // student out while it makes its mind up.
      final AppUpdate? update = ref.read(appUpdateProvider).value;
      final bool blocked = update?.isBlocking ?? false;
      if (blocked) {
        return state.matchedLocation == Routes.update ? null : Routes.update;
      }
      if (state.matchedLocation == Routes.update) {
        // Updated, or the floor was lifted. Either way this screen is over.
        return Routes.home;
      }

      // While `sessionProvider` is still reading the keystore there is no
      // verdict, and returning null here let the first frame through to
      // whatever `initialLocation` says — the timetable. A student who was not
      // signed in saw it for a moment and was then sent to sign-in, so the app
      // looked like it had let them in and taken it back.
      //
      // `signedInAtLaunch` is the same question, answered in `bootstrap()`
      // before the first frame exists. The provider still decides the moment
      // it resolves, and it is the only thing consulted after that: signing
      // out sets its state directly, with no loading in between.
      final AsyncValue<Session> session = ref.read(sessionProvider);
      final bool signedIn = session.isLoading
          ? ref.read(servicesProvider).signedInAtLaunch
          : session.value?.isSignedIn ?? false;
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
    // Anything that does not match goes home, quietly.
    //
    // This is the backstop under the widgets, not the mechanism: a widget tap
    // carries a URI the app reads through `home_widget` and turns into a route
    // itself (`WidgetLaunch`), and Flutter's own deep linking is switched off
    // in `AndroidManifest.xml` and `Info.plist` so that nothing else can hand
    // the router a location it has never heard of.
    //
    // It is here because something did, for months. Jetpack Glance stamps a
    // synthetic `glance-action:CALLBACK?appWidgetId=…` URI on any widget
    // launch intent that has no data of its own, purely to keep its
    // `PendingIntent`s distinct — and Flutter's deep linking, which defaults
    // to *on*, handed that string straight to go_router. Tapping the widget
    // opened "Page not found". A student should never meet a routing error,
    // whatever we got wrong upstream of it: `onException` keeps the current
    // page and navigates, so there is no error screen to see even for a
    // moment.
    onException: (BuildContext context, GoRouterState state, GoRouter router) {
      router.go(Routes.home);
    },
    routes: <RouteBase>[
      GoRoute(
        path: Routes.home,
        builder: (BuildContext context, GoRouterState state) =>
            StudentShell(onSignedOut: () => context.go(Routes.signIn)),
      ),
      GoRoute(
        path: Routes.scheduleToday,
        builder: (BuildContext context, GoRouterState state) => StudentShell(
          initialTab: StudentShell.todayTab,
          onSignedOut: () => context.go(Routes.signIn),
        ),
      ),
      GoRoute(
        path: Routes.update,
        builder: (BuildContext context, GoRouterState state) =>
            const UpdateBlockedScreen(),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (BuildContext context, GoRouterState state) =>
            SignInScreen(onSignedIn: () => context.go(Routes.home)),
      ),
    ],
  );
});
