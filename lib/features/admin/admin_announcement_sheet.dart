import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/admin_repository.dart';
import '../../design/components/buttons.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/segmented_control.dart';
import '../../design/components/sheet.dart';
import '../../design/components/text_field.dart';
import '../../design/components/toast.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// Writes an announcement and sends it, or corrects one already out.
///
/// Readme §6.3: a title, a message, and an audience — everyone, or selected
/// courses. Sending pushes a notification and adds it to the Updates feed.
///
/// Pass [existing] to edit instead. Announcements used to be write-once, so a
/// typo stayed a typo and the only remedy was a second announcement correcting
/// the first — which leaves both in the feed.
Future<void> showAnnouncementSheet(
  BuildContext context,
  WidgetRef ref, {
  Announcement? existing,
}) {
  final L l10n = L.of(context);
  return showUSheet<void>(
    context,
    title: existing == null
        ? l10n.adminAnnouncementTitle
        : l10n.adminEditAnnouncement,
    builder: (BuildContext sheet) => _AnnouncementForm(existing: existing),
  );
}

enum _Audience { everyone, selected }

class _AnnouncementForm extends ConsumerStatefulWidget {
  const _AnnouncementForm({this.existing});

  final Announcement? existing;

  @override
  ConsumerState<_AnnouncementForm> createState() => _AnnouncementFormState();
}

class _AnnouncementFormState extends ConsumerState<_AnnouncementForm> {
  late final TextEditingController _title = TextEditingController(
    text: widget.existing?.title ?? '',
  );
  late final TextEditingController _body = TextEditingController(
    text: widget.existing?.body ?? '',
  );

  late _Audience _audience = widget.existing?.courseIds == null
      ? _Audience.everyone
      : _Audience.selected;
  late final Set<String> _courseIds = <String>{
    ...?widget.existing?.courseIds,
  };
  bool _busy = false;

  bool get _isEditing => widget.existing != null;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  bool get _canSend =>
      !_busy &&
      _title.text.trim().isNotEmpty &&
      _body.text.trim().isNotEmpty &&
      (_audience == _Audience.everyone || _courseIds.isNotEmpty);

  Future<void> _send() async {
    setState(() => _busy = true);
    final L l10n = L.of(context);

    final List<String>? courseIds = _audience == _Audience.everyone
        ? null
        : _courseIds.toList(growable: false);
    final AdminRepository admin = ref.read(adminRepositoryProvider);
    final Announcement? existing = widget.existing;

    if (existing == null) {
      await admin.createAnnouncement(
        title: _title.text,
        body: _body.text,
        courseIds: courseIds,
      );
    } else {
      await admin.updateAnnouncement(
        id: existing.id,
        title: _title.text,
        body: _body.text,
        courseIds: courseIds,
      );
    }
    invalidateAdminData(ref);

    if (mounted) {
      Navigator.of(context).pop();
      showUToast(
        context,
        existing == null
            ? l10n.adminAnnouncementSent
            : l10n.adminAnnouncementSaved,
        success: true,
      );
    }
  }

  /// Withdrawing is confirmed, unlike deleting a lesson, because students have
  /// already read this one and it cannot be brought back.
  Future<void> _confirmDelete() async {
    final L l10n = L.of(context);
    await showUSheet<void>(
      context,
      title: l10n.adminDeleteAnnouncement,
      builder: (BuildContext sheet) => Padding(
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
              l10n.adminDeleteAnnouncementBody,
              style: UText.body.copyWith(color: UColor.textSecondary),
            ),
            const SizedBox(height: USpace.s24),
            UPrimaryButton(
              label: l10n.actionDelete,
              destructive: true,
              onPressed: () {
                Navigator.of(sheet).pop();
                unawaited(_delete());
              },
            ),
            const SizedBox(height: USpace.s8),
            Center(
              child: UTextButton(
                label: l10n.actionCancel,
                onPressed: () => Navigator.of(sheet).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete() async {
    final L l10n = L.of(context);
    setState(() => _busy = true);
    await ref
        .read(adminRepositoryProvider)
        .deleteAnnouncement(widget.existing!.id);
    invalidateAdminData(ref);

    if (mounted) {
      Navigator.of(context).pop();
      showUToast(context, l10n.adminAnnouncementDeleted, success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final List<Course> courses =
        ref.watch(adminCoursesProvider).value ?? const <Course>[];

    return Padding(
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
          UTextField(
            controller: _title,
            label: l10n.adminAnnouncementHeading,
            autofocus: true,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: USpace.s16),
          UTextField(
            controller: _body,
            label: l10n.adminAnnouncementBody,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: USpace.s20),
          USegmentedControl<_Audience>(
            segments: <({_Audience value, String label})>[
              (value: _Audience.everyone, label: l10n.adminAudienceEveryone),
              (value: _Audience.selected, label: l10n.adminAudienceSelected),
            ],
            value: _audience,
            onChanged: (_Audience next) => setState(() => _audience = next),
          ),
          if (_audience == _Audience.selected) ...<Widget>[
            const SizedBox(height: USpace.s16),
            UListSection(
              children: <Widget>[
                for (final Course course in courses)
                  UListRow(
                    label: course.shortName,
                    showChevron: false,
                    onTap: () => setState(() {
                      if (!_courseIds.remove(course.id)) {
                        _courseIds.add(course.id);
                      }
                    }),
                    trailing: _courseIds.contains(course.id)
                        ? const Icon(UIcons.check, size: 20, color: UColor.next)
                        : const SizedBox(width: 20),
                  ),
              ],
            ),
          ],
          const SizedBox(height: USpace.s24),
          UPrimaryButton(
            label: _isEditing ? l10n.actionSave : l10n.adminSend,
            busy: _busy,
            onPressed: _canSend ? _send : null,
          ),
          if (_isEditing) ...<Widget>[
            const SizedBox(height: USpace.s8),
            Center(
              child: UTextButton(
                label: l10n.adminDeleteAnnouncement,
                destructive: true,
                onPressed: _busy ? null : _confirmDelete,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
