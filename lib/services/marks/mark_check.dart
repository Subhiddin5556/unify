import '../../data/portal/portal_api.dart';
import '../../data/portal/portal_client.dart';
import '../../data/portal/portal_credentials.dart';
import '../../domain/models.dart';

/// The mark book, signing in again if the token has expired.
///
/// **This is what the feature turns on.** The portal expires tokens on its
/// own schedule and has no refresh call, so a phone that has not opened the
/// app for a day is holding a dead one — and that phone is exactly the one
/// this task exists for. Without a renewal here the call threw
/// [PortalUnauthorized], the dispatcher swallowed it, and the student was
/// told about no mark until they next opened the app and read it themselves,
/// which is the thing the notification was for.
///
/// The repository does this through `_authorised`, but the repository is not
/// out here: this isolate has no cache, no providers and no screens. So the
/// same three steps, once, by hand.
///
/// Null when there is nothing to be had — no password kept, a password the
/// portal now refuses, or no network. Each one leaves the phone as it was.
Future<GradeBook?> fetchGradeBook(
  PortalApi api,
  PortalCredentials credentials,
  PortalSession session,
) async {
  try {
    return await api.grades(session.token);
  } on PortalUnauthorized {
    if (!session.canRenew) {
      return null;
    }
    // Falls through to the renewal below.
  } on PortalFailure {
    // Offline, rate limited, or a portal that does not publish marks. None
    // of them is worth a second request and none of them is news.
    return null;
  }
  try {
    final ({String token, StudentProfile profile}) fresh = await api.signIn(
      username: session.student.username,
      password: session.password!,
    );
    final PortalSession renewed = session.renewed(
      student: session.student.mergedWith(fresh.profile),
      token: fresh.token,
    );
    // Written back, so the next run and the next launch start from the live
    // token rather than renewing again.
    await credentials.write(renewed);
    return await api.grades(renewed.token);
  } on PortalFailure {
    // A refused password is the one case only the student can fix, and the
    // app will ask them the next time they open it. Nothing to say here.
    return null;
  }
}
