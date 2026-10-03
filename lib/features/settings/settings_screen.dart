import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config.dart';
import '../../app/providers.dart';
import '../../data/notification_preferences.dart';
import '../../design/components/buttons.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/sheet.dart';
import '../../design/components/toast.dart';
import '../../design/components/toggle.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../../services/notifications/notification_service.dart';
import 'battery_help_screen.dart';

/// Grouped inset lists, the way iOS does settings.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({
    super.key,
    this.onLeftCourse,
    this.onOpenGallery,
    this.isPreview = false,
  });

  /// True when an admin is looking at another course through the preview.
  /// Everything that would write to the real session is hidden.
  final bool isPreview;

  final VoidCallback? onLeftCourse;
  final VoidCallback? onOpenGallery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final StudentContext? data = ref.watch(studentContextProvider).value;
    final NotificationPrefs prefs =
        ref.watch(notificationPrefsProvider).value ??
        NotificationPrefs.defaults;
    final NotificationPrefsNotifier notify = ref.read(
      notificationPrefsProvider.notifier,
    );

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.tabSettings,
        slivers: <Widget>[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              USpace.screenX,
              USpace.s8,
              USpace.screenX,
              USpace.s40 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(<Widget>[
                if (data != null) ...<Widget>[
                  UListSection(
                    header: l10n.settingsCourse,
                    children: <Widget>[
                      UListRow(
                        label: data.course.title,
                        showChevron: false,
                      ),
                      if (data.course.hasSubgroups && !isPreview)
                        UListRow(
                          label: l10n.settingsSubgroup,
                          value: data.subgroup == Subgroup.all
                              ? l10n.subgroupWhole
                              : l10n.subgroupNumbered(data.subgroup),
                          onTap: () => _pickSubgroup(context, ref, data),
                        ),
                      if (!isPreview)
                        UListRow(
                          label: l10n.settingsLeaveCourse,
                          destructive: true,
                          showChevron: false,
                          onTap: () => _confirmLeave(context, ref),
                        ),
                    ],
                  ),
                  const SizedBox(height: USpace.s32),
                ],
                UListSection(
                  header: l10n.settingsNotifications,
                  footer: l10n.settingsNotificationsFooter,
                  children: <Widget>[
                    UListRow(
                      label: l10n.settingsDailySummary,
                      trailing: UToggle(
                        value: prefs.dailySummary,
                        onChanged: (bool on) =>
                            notify.setDailySummary(enabled: on),
                      ),
                    ),
                    if (prefs.dailySummary)
                      UListRow(
                        label: l10n.settingsSummaryTime,
                        value: prefs.summaryTime.format(),
                        onTap: () => _pickSummaryTime(context, notify, prefs),
                      ),
                    UListRow(
                      label: l10n.settingsBeforeClass,
                      trailing: UToggle(
                        value: prefs.beforeClass,
                        onChanged: (bool on) =>
                            notify.setBeforeClass(enabled: on),
                      ),
                    ),
                    if (prefs.beforeClass)
                      UListRow(
                        label: l10n.settingsRemindMe,
                        value: l10n.settingsMinutesBefore(prefs.minutesBefore),
                        onTap: () => _pickLeadTime(context, notify, prefs),
                      ),
                    UListRow(
                      label: l10n.settingsTestNotification,
                      showChevron: false,
                      onTap: () async {
                        final NotificationService service = ref.read(
                          notificationServiceProvider,
                        );
                        await service.initialise(l10n);
                        // Asking only when it is actually needed: a student who
                        // taps this has already decided they want one.
                        if (!await service.hasPermission()) {
                          await service.requestPermission();
                        }
                        // Every branch below says something. Tapping this and
                        // watching nothing happen is the one outcome that
                        // leaves a student unable to tell a refused permission
                        // from a broken app.
                        if (!context.mounted) {
                          return;
                        }
                        if (!await service.hasPermission()) {
                          if (context.mounted) {
                            showUToast(
                              context,
                              l10n.settingsTestBlocked,
                              isError: true,
                            );
                          }
                          return;
                        }
                        final bool sent = await service.showTest(l10n);
                        if (!context.mounted) {
                          return;
                        }
                        showUToast(
                          context,
                          sent
                              ? l10n.settingsTestSent
                              : l10n.settingsTestFailed,
                          success: sent,
                          isError: !sent,
                        );
                      },
                    ),
                    UListRow(
                      label: l10n.settingsBatteryHelp,
                      onTap: () => Navigator.of(context).push<void>(
                        PageRouteBuilder<void>(
                          pageBuilder: (_, _, _) => const BatteryHelpScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: USpace.s32),
                UListSection(
                  header: l10n.settingsAbout,
                  footer: l10n.tagline,
                  children: <Widget>[
                    const UListRow(
                      label: 'Unify',
                      value: '1.1.0',
                      showChevron: false,
                    ),
                    if (UnifyConfig.demo)
                      UListRow(
                        label: l10n.settingsDesignGallery,
                        onTap: onOpenGallery,
                      ),
                  ],
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickSubgroup(
    BuildContext context,
    WidgetRef ref,
    StudentContext data,
  ) {
    final L l10n = L.of(context);
    return showUSheet<void>(
      context,
      title: l10n.settingsSubgroup,
      builder: (BuildContext sheetContext) => _ChoiceList<int>(
        options: <(int, String)>[
          (Subgroup.all, l10n.subgroupWhole),
          (1, l10n.subgroupNumbered(1)),
          (2, l10n.subgroupNumbered(2)),
        ],
        selected: data.subgroup,
        onSelected: (int value) {
          ref.read(sessionProvider.notifier).chooseSubgroup(value);
          Navigator.of(sheetContext).pop();
        },
      ),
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

  Future<void> _confirmLeave(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    return showUSheet<void>(
      context,
      title: l10n.settingsLeaveConfirmTitle,
      builder: (BuildContext sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(
          USpace.screenX,
          0,
          USpace.screenX,
          USpace.s16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.settingsLeaveConfirmBody,
              style: UText.body.copyWith(color: UColor.textSecondary),
            ),
            const SizedBox(height: USpace.s24),
            UPrimaryButton(
              label: l10n.actionLeave,
              destructive: true,
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                await ref.read(sessionProvider.notifier).leaveCourse();
                onLeftCourse?.call();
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
}

/// A list of options with a check beside the current one.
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
