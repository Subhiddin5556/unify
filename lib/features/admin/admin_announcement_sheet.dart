import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/segmented_control.dart';
import '../../design/components/sheet.dart';
import '../../design/components/text_field.dart';
import '../../design/components/toast.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// Writes an announcement and sends it.
///
/// Readme §6.3: a title, a message, and an audience — everyone, or selected
/// courses. Sending pushes a notification and adds it to the Updates feed.
Future<void> showAnnouncementSheet(BuildContext context, WidgetRef ref) {
  final L l10n = L.of(context);
  return showUSheet<void>(
    context,
    title: l10n.adminAnnouncementTitle,
    builder: (BuildContext sheet) => const _AnnouncementForm(),
  );
}

enum _Audience { everyone, selected }

class _AnnouncementForm extends ConsumerStatefulWidget {
  const _AnnouncementForm();

  @override
  ConsumerState<_AnnouncementForm> createState() => _AnnouncementFormState();
}

class _AnnouncementFormState extends ConsumerState<_AnnouncementForm> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _body = TextEditingController();

  _Audience _audience = _Audience.everyone;
  final Set<String> _courseIds = <String>{};
  bool _busy = false;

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

    await ref
        .read(adminRepositoryProvider)
        .createAnnouncement(
          title: _title.text,
          body: _body.text,
          courseIds: _audience == _Audience.everyone
              ? null
              : _courseIds.toList(growable: false),
        );
    invalidateAdminData(ref);

    if (mounted) {
      Navigator.of(context).pop();
      showUToast(context, l10n.adminAnnouncementSent, success: true);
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
            label: l10n.adminSend,
            busy: _busy,
            onPressed: _canSend ? _send : null,
          ),
        ],
      ),
    );
  }
}
