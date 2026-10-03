import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/repository.dart';
import '../../design/components/buttons.dart';
import '../../design/components/code_input.dart';
import '../../design/logo.dart';
import '../../design/motion.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/code.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// The way in, for everyone.
///
/// A course code opens the student app. The admin's private code, typed into the
/// same field, opens the admin panel — the field simply grows past six
/// characters, so a student never learns the path exists.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key, this.onJoined, this.onAdminUnlocked});

  /// Called with the course that was joined, so the caller knows whether to
  /// ask about subgroups.
  final ValueChanged<Course>? onJoined;
  final VoidCallback? onAdminUnlocked;

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final TextEditingController _controller = TextEditingController();

  /// The form appears only once the mark has finished drawing.
  bool _ready = false;
  bool _busy = false;
  UCodeStatus _status = UCodeStatus.idle;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTyping);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTyping);
    _controller.dispose();
    super.dispose();
  }

  void _onTyping() {
    // Clearing the error as soon as they start fixing it keeps the screen calm.
    if (_status != UCodeStatus.idle || _error != null) {
      setState(() {
        _status = UCodeStatus.idle;
        _error = null;
      });
    } else {
      setState(() {});
    }
  }

  String get _code => UnifyCode.normalize(_controller.text);
  bool get _canSubmit =>
      !_busy && _code.length >= UnifyCode.courseLength;

  Future<void> _submit() async {
    if (!_canSubmit) {
      return;
    }
    setState(() => _busy = true);
    final L l10n = L.of(context);

    final RedeemResult result =
        await ref.read(sessionProvider.notifier).redeem(_code);
    if (!mounted) {
      return;
    }

    switch (result) {
      case JoinedCourse(course: final Course course):
        setState(() {
          _busy = false;
          _status = UCodeStatus.accepted;
        });
        // Let the boxes fill and the checkmark draw before moving on.
        await Future<void>.delayed(const Duration(milliseconds: 900));
        if (mounted) {
          widget.onJoined?.call(course);
        }
      case UnlockedAdmin():
        setState(() => _busy = false);
        widget.onAdminUnlocked?.call();
      case CodeRejected(rateLimited: final bool rateLimited):
        setState(() {
          _busy = false;
          _status = UCodeStatus.error;
          _error = rateLimited ? l10n.codeRateLimited : l10n.codeNoMatch;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    // There is no Scaffold here to resize when the keyboard opens, so the
    // insets are handled directly: the content scrolls, and the space the
    // keyboard takes is reserved below it. Without this the code boxes and the
    // Continue button sit underneath the keyboard, which is exactly where you
    // need to see them.
    final double keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final bool keyboardUp = keyboard > 0;

    return ColoredBox(
      color: UColor.bg,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double available = constraints.maxHeight - keyboard;

            return SingleChildScrollView(
              padding: EdgeInsets.only(
                left: USpace.screenX,
                right: USpace.screenX,
                bottom: keyboard,
              ),
              child: ConstrainedBox(
                // Fills the screen when there is room, scrolls when there isn't.
                constraints: BoxConstraints(
                  minHeight: available > 0 ? available : 0,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SizedBox(height: keyboardUp ? USpace.s16 : USpace.s40),
                    // The mark steps aside entirely while typing. On a short
                    // phone there is not room for it and the form above a
                    // keyboard, and the form is what matters at that moment.
                    //
                    // Offstage rather than a conditional child: the lockup stays
                    // mounted, so its draw finishes and onFinished still fires.
                    // Unmounting it would leave _ready false and the form
                    // invisible for good.
                    Offstage(
                      offstage: keyboardUp,
                      child: Center(
                        child: UnifyLockup(
                          markSize: 88,
                          onFinished: () {
                            if (mounted && !_ready) {
                              setState(() => _ready = true);
                            }
                          },
                        ),
                      ),
                    ),
                    SizedBox(height: keyboardUp ? 0 : USpace.s56),
                    AnimatedOpacity(
                      opacity: _ready ? 1 : 0,
                      duration: motionDuration(context),
                      curve: UMotion.easeOut,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(l10n.welcomeTitle, style: UText.title2),
                          const SizedBox(height: USpace.s8),
                          Text(
                            l10n.welcomeSubtitle,
                            style: UText.subheadline.copyWith(
                              color: UColor.textSecondary,
                            ),
                          ),
                          const SizedBox(height: USpace.s24),
                          UCodeInput(
                            controller: _controller,
                            status: _status,
                            autofocus: false,
                            onSubmitted: (_) => _submit(),
                          ),
                          SizedBox(
                            height: USpace.s32,
                            child: _error == null
                                ? null
                                : Padding(
                                    padding: const EdgeInsets.only(
                                      top: USpace.s12,
                                    ),
                                    child: Text(
                                      _error!,
                                      style: UText.footnote.copyWith(
                                        color: UColor.danger,
                                      ),
                                    ),
                                  ),
                          ),
                          UPrimaryButton(
                            label: l10n.actionContinue,
                            busy: _busy,
                            onPressed: _canSubmit ? _submit : null,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: keyboardUp ? USpace.s24 : USpace.s40),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
