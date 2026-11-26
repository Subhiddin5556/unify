import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config.dart';
import '../../app/links.dart';
import '../../app/providers.dart';
import '../../data/notification_preferences.dart';
import '../../design/components/buttons.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/sheet.dart';
import '../../design/components/toast.dart';
import '../../design/components/toggle.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../../services/notifications/notification_service.dart';
import 'contact_developer.dart';

/// What the student has asked to be told, and when — plus the build they are
/// running.
///
/// These rows were a Settings tab of their own. Settings became Profile, and a
/// handful of notification switches did not earn a tab, so they live here as a
/// section near the bottom.
class NotificationSettings extends ConsumerWidget {
  const NotificationSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final NotificationPrefs prefs =
        ref.watch(notificationPrefsProvider).value ??
        NotificationPrefs.defaults;
    final NotificationPrefsNotifier notify = ref.read(
      notificationPrefsProvider.notifier,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        UListSection(
          header: l10n.settingsNotifications,
          children: <Widget>[
            UListRow(
              label: l10n.settingsDailySummary,
              icon: UIcons.updates,
              trailing: UToggle(
                value: prefs.dailySummary,
                onChanged: (bool on) => notify.setDailySummary(enabled: on),
              ),
            ),
            if (prefs.dailySummary)
              UListRow(
                label: l10n.settingsSummaryTime,
                icon: UIcons.today,
                value: prefs.summaryTime.format(),
                onTap: () => _pickSummaryTime(context, notify, prefs),
              ),
            UListRow(
              label: l10n.settingsBeforeClass,
              icon: UIcons.remind,
              trailing: UToggle(
                value: prefs.beforeClass,
                onChanged: (bool on) => notify.setBeforeClass(enabled: on),
              ),
            ),
            if (prefs.beforeClass)
              UListRow(
                label: l10n.settingsRemindMe,
                icon: UIcons.late,
                value: l10n.settingsMinutesBefore(prefs.minutesBefore),
                onTap: () => _pickLeadTime(context, notify, prefs),
              ),
            // The one notification here that is not about the timetable.
            // It is last because it is the newest, and separate in the
            // phone's own settings so a student can keep marks and silence
            // everything else.
            UListRow(
              label: l10n.settingsMarkAlerts,
              icon: UIcons.grades,
              trailing: UToggle(
                value: prefs.newMarks,
                onChanged: (bool on) => notify.setNewMarks(enabled: on),
              ),
            ),
            UListRow(
              label: l10n.settingsTestNotification,
              icon: UIcons.send,
              showChevron: false,
              onTap: () async {
                // The service does the whole sequence and says which
                // part failed. Every outcome is reported: tapping this
                // and watching nothing happen is what made a refused
                // permission indistinguishable from a broken app.
                final TestNotification result = await ref
                    .read(notificationServiceProvider)
                    .sendTest(l10n);
                if (!context.mounted) {
                  return;
                }
                showUToast(
                  context,
                  switch (result) {
                    TestNotification.sent => l10n.settingsTestSent,
                    // Each platform's own Settings path. Sending an iPhone to
                    // "Settings → Apps → Unify → Notifications" is sending it
                    // somewhere that does not exist, which reads as the app
                    // not knowing what it is running on.
                    TestNotification.noPermission =>
                      defaultTargetPlatform == TargetPlatform.iOS
                          ? l10n.settingsTestBlockedIos
                          : l10n.settingsTestBlocked,
                    TestNotification.notReady => l10n.settingsTestFailed,
                  },
                  success: result == TestNotification.sent,
                  isError: result != TestNotification.sent,
                );
              },
            ),
          ],
        ),
        const SizedBox(height: USpace.s32),
        UListSection(
          header: l10n.settingsAbout,
          children: <Widget>[
            // The one row on this screen a student might actually need, so it
            // leads: the app has no feedback form, no support site and nobody
            // behind a ticket queue, and until now a bug nobody could report
            // was a bug nobody heard about. It opens the phone's own mail app
            // with the address, a subject and the build already filled in —
            // see `contactDeveloper`.
            //
            // **Built, and not shown.** `kContactDeveloperEnabled` is false,
            // so this is the one place in the app that knows the row exists
            // and the row is nowhere on screen. Everything behind it works;
            // turning the flag on is the whole of putting it back.
            if (kContactDeveloperEnabled)
              UListRow(
                label: l10n.settingsContact,
                icon: UIcons.send,
                // The chevron means "another screen in this app". This leaves
                // for the mail app, which is what `openExternal` says on every
                // other row in Unify that does the same thing.
                showChevron: false,
                trailing: const Icon(
                  UIcons.openExternal,
                  size: 16,
                  color: UColor.textTertiary,
                ),
                onTap: () => contactDeveloper(context),
              ),
            // Google Play's User Data policy asks for a privacy policy in
            // the Play Console *and* "within the app itself", of every app,
            // including one that collects nothing. These two rows are that
            // second half. They open the published documents rather than
            // carrying a copy: one page to keep current instead of two, and
            // the student sees an address bar, which is the thing that makes
            // a policy checkable.
            UListRow(
              label: l10n.privacyOpen,
              icon: UIcons.privacy,
              onTap: () => _openLegal(context, ref, UnifyConfig.legalUrl),
            ),
            UListRow(
              label: l10n.termsOpen,
              icon: UIcons.privacy,
              onTap: () => _openLegal(context, ref, UnifyConfig.termsUrl),
            ),
            UListRow(
              label: 'Unify',
              icon: UIcons.info,
              // The version *and* the build behind it. The version alone was
              // noise of a worse kind: it reads v1.2.0 on every build ever
              // made, so nobody holding the phone — a student reporting a bug,
              // or whoever is fixing it — could tell a fresh install from the
              // copy already on it. The build number is the smallest thing
              // that can say, and `build.sh` prints the one it just made.
              //
              // The build *stamp* stays out of it: a date and time beside the
              // version answered the same question during development and is
              // the noise a student does not need.
              value: 'v${UnifyConfig.versionLabel}',
              showChevron: false,
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickLeadTime(
    BuildContext context,
    NotificationPrefsNotifier notify,
    NotificationPrefs prefs,
  ) {
    final L l10n = L.of(context);
    return showUSheet<void>(
      context,
      title: l10n.settingsBeforeClass,
      builder: (BuildContext sheetContext) => _ChoiceList<int>(
        options: NotificationPrefs.leadTimeChoices
            .map((int m) => (m, l10n.settingsMinutesBefore(m)))
            .toList(growable: false),
        selected: prefs.minutesBefore,
        onSelected: (int value) {
          notify.setMinutesBefore(value);
          Navigator.of(sheetContext).pop();
        },
      ),
    );
  }

  Future<void> _pickSummaryTime(
    BuildContext context,
    NotificationPrefsNotifier notify,
    NotificationPrefs prefs,
  ) {
    final L l10n = L.of(context);
    // Whole hours in the evening: a minute-accurate picker would be precision
    // nobody needs for "remind me tonight".
    final List<(LocalTime, String)> options = <int>[18, 19, 20, 21, 22]
        .map((int hour) {
          final LocalTime time = LocalTime(hour, 0);
          return (time, time.format());
        })
        .toList(growable: false);

    return showUSheet<void>(
      context,
      title: l10n.settingsSummaryTime,
      builder: (BuildContext sheetContext) => _ChoiceList<LocalTime>(
        options: options,
        selected: prefs.summaryTime,
        onSelected: (LocalTime value) {
          notify.setSummaryTime(value);
          Navigator.of(sheetContext).pop();
        },
      ),
    );
  }
}

/// "Log out", and the sheet that asks first.
class SignOutSection extends ConsumerWidget {
  const SignOutSection({super.key, this.onSignedOut});

  final VoidCallback? onSignedOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);

    return UListSection(
      children: <Widget>[
        UListRow(
          label: l10n.settingsSignOut,
          icon: UIcons.signOut,
          destructive: true,
          showChevron: false,
          onTap: () => _confirm(context, ref, l10n),
        ),
      ],
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref, L l10n) =>
      showUSheet<void>(
        context,
        // The title is the question in full — "Are you sure you want to sign
        // out?" — and the buttons answer it. It used to read "Sign out?" over
        // a button reading "Sign out", which is the same two words twice: a
        // sheet that looked like a label with a confirm on it rather than one
        // asking anything, and a student tapping through it at speed had been
        // asked nothing.
        title: l10n.settingsSignOutTitle,
        builder: (BuildContext sheetContext) => Padding(
          padding: const EdgeInsets.fromLTRB(
            USpace.screenX,
            USpace.s8,
            USpace.screenX,
            USpace.s16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // One line, and only because it is the one that could change
              // the answer: signing out clears the password "Stay signed in"
              // kept, so coming back needs it typed again. The paragraph that
              // used to sit here said the timetable comes off the phone and
              // returns on the next sign-in — true, and not something anybody
              // reads at the moment they have decided to leave.
              Text(
                l10n.settingsSignOutBody,
                style: UText.subheadline.copyWith(color: UColor.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: USpace.s20),
              UPrimaryButton(
                label: l10n.settingsSignOut,
                destructive: true,
                onPressed: () async {
                  Navigator.of(sheetContext).pop();
                  await ref.read(sessionProvider.notifier).signOut();
                  onSignedOut?.call();
                },
              ),
              const SizedBox(height: USpace.s8),
              Center(
                child: UTextButton(
                  label: l10n.actionCancel,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ),
            ],
          ),
        ),
      );
}

class _ChoiceList<T> extends StatelessWidget {
  const _ChoiceList({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      USpace.screenX,
      0,
      USpace.screenX,
      USpace.s16,
    ),
    child: UListSection(
      children: <Widget>[
        for (final (T value, String label) option in options)
          UListRow(
            label: option.$2,
            showChevron: false,
            onTap: () => onSelected(option.$1),
            trailing: option.$1 == selected
                ? const Icon(UIcons.check, size: 20, color: UColor.now)
                : const SizedBox(width: 20),
          ),
      ],
    ),
  );
}

/// Opens one of the two published documents.
///
/// [LinkOpener] decides whether that is an in-app browser or the phone's own,
/// from `LINK_OPEN_MODE`.
Future<void> _openLegal(BuildContext context, WidgetRef ref, String url) async {
  final L l10n = L.of(context);
  final bool opened = await ref.read(linkOpenerProvider).open(Uri.parse(url));
  if (!opened && context.mounted) {
    showUToast(context, l10n.signInLegalFailed, isError: true);
  }
}
