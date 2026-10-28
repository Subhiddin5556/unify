import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/repository.dart';
import '../../design/components/buttons.dart';
import '../../design/components/text_field.dart';
import '../../design/components/toggle.dart';
import '../../design/haptics.dart';
import '../../design/logo.dart';
import '../../design/motion.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../l10n/app_localizations.dart';

/// The way in.
///
/// There is no Unify account: a student signs in with the portal username and
/// password they already have, and everything in the app is theirs — their
/// lessons, their register, their marks. Nothing is typed twice and no code
/// has to be shared around a group chat.
///
/// Ideally typed once and never again. The fields sit in an [AutofillGroup],
/// so the phone's own password manager offers to save the login the moment the
/// portal accepts it and fills it in on any later visit; and "Stay signed in"
/// keeps the password in the keystore, which is what lets the app replace an
/// expired token by itself instead of landing anyone back here.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key, this.onSignedIn});

  final VoidCallback? onSignedIn;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final TextEditingController _username = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();

  /// The form appears only once the mark has finished drawing.
  bool _ready = false;
  bool _busy = false;
  String? _error;

  /// On by default: the portal expires tokens on its own schedule and has no
  /// refresh call, so off means being asked to sign in again every few days.
  bool _stay = true;

  @override
  void initState() {
    super.initState();
    _username.addListener(_onTyping);
    _password.addListener(_onTyping);
  }

  @override
  void dispose() {
    _username
      ..removeListener(_onTyping)
      ..dispose();
    _password
      ..removeListener(_onTyping)
      ..dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  /// Clearing the error as soon as they start fixing it keeps the screen calm.
  void _onTyping() {
    if (_error != null) {
      setState(() => _error = null);
    } else {
      setState(() {});
    }
  }

  bool get _canSubmit =>
      !_busy && _username.text.trim().isNotEmpty && _password.text.isNotEmpty;

  Future<void> _submit() async {
    if (!_canSubmit) {
      return;
    }
    // Read before the await: the words are needed on the far side of the
    // round trip, and a BuildContext must not be used across one.
    final L l10n = L.of(context);
    UHaptics.light();
    setState(() => _busy = true);

    final SignInResult result;
    try {
      result = await ref
          .read(sessionProvider.notifier)
          .signIn(
            username: _username.text,
            password: _password.text,
            staySignedIn: _stay,
          );
    } on Object {
      // Nothing above this catches a platform channel giving way — a keystore
      // that refuses, a plugin that is not there. Before this, such a failure
      // came out here as an unhandled error and left the button spinning for
      // ever, which looks exactly like a login that never answered.
      if (mounted) {
        _fail(l10n.signInBlocked);
      }
      return;
    }
    if (!mounted) {
      return;
    }

    switch (result) {
      case SignedIn():
        UHaptics.success();
        // Now that the portal has accepted them, the phone is told the form is
        // done with — which is what makes it offer to save the login. Called
        // only on success, so a mistyped password is never what gets saved.
        TextInput.finishAutofillContext();
        // And this is where Android asks about notifications: one system
        // dialog, at the moment a student has just chosen to be here. There is
        // no screen of Unify's own in front of it any more.
        await ref.read(notificationServiceProvider).askToNotify(l10n);
        if (!mounted) {
          return;
        }
        setState(() => _busy = false);
        widget.onSignedIn?.call();
      case SignInRejected():
        _fail(l10n.signInWrongDetails);
      case SignInUnavailable():
        _fail(l10n.signInOffline);
      case SignInBlocked():
        _fail(l10n.signInBlocked);
      case SignInNoKey():
        _fail(l10n.signInNoKey);
    }
  }

  void _fail(String message) {
    UHaptics.error();
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    // There is no Scaffold here to resize when the keyboard opens, so the
    // insets are handled directly: the content scrolls, and the space the
    // keyboard takes is reserved below it. Without this the fields and the
    // button sit underneath the keyboard, which is exactly where you need to
    // see them.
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
                    SizedBox(height: keyboardUp ? 0 : USpace.s40),
                    AnimatedOpacity(
                      opacity: _ready ? 1 : 0,
                      duration: motionDuration(context),
                      curve: UMotion.easeOut,
                      child: _form(l10n, keyboardUp: keyboardUp),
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

  Widget _form(L l10n, {required bool keyboardUp}) => AutofillGroup(
    // Cancelled on dispose, not committed: the save prompt is raised by hand
    // in [_submit], once the portal has accepted the details. Committing here
    // would also offer to save a password that was refused, or one abandoned
    // half-typed by someone backing out of the screen.
    onDisposeAction: AutofillContextAction.cancel,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l10n.signInTitle, style: UText.title2),
        // Which account to use is worth saying once, before they start typing.
        // Once the keyboard is up they are past needing it, and on a 360×640
        // phone with a tall keyboard it is the difference between the button
        // being on screen and being scrolled off it.
        if (!keyboardUp) ...<Widget>[
          const SizedBox(height: USpace.s8),
          Text(
            l10n.signInSubtitle,
            style: UText.subheadline.copyWith(color: UColor.textSecondary),
          ),
        ],
        SizedBox(height: keyboardUp ? USpace.s16 : USpace.s24),
        UTextField(
          controller: _username,
          label: l10n.signInUsername,
          textCapitalization: TextCapitalization.none,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
          enabled: !_busy,
          autofillHints: const <String>[AutofillHints.username],
          onSubmitted: (_) => _passwordFocus.requestFocus(),
        ),
        const SizedBox(height: USpace.s16),
        UTextField(
          controller: _password,
          focusNode: _passwordFocus,
          label: l10n.signInPassword,
          textCapitalization: TextCapitalization.none,
          obscureText: true,
          revealLabel: l10n.signInShowPassword,
          hideLabel: l10n.signInHidePassword,
          textInputAction: TextInputAction.go,
          enabled: !_busy,
          autofillHints: const <String>[AutofillHints.password],
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: USpace.s8),
        _staySignedIn(l10n),
        SizedBox(
          height: USpace.s32,
          child: _error == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: USpace.s12),
                  child: Text(
                    _error!,
                    style: UText.footnote.copyWith(color: UColor.danger),
                  ),
                ),
        ),
        UPrimaryButton(
          label: l10n.signInAction,
          busy: _busy,
          onPressed: _canSubmit ? _submit : null,
        ),
      ],
    ),
  );

  /// Whether the app may keep the password, so it can get a fresh token when
  /// the portal expires this one.
  ///
  /// A switch rather than a silent default, because what it turns on is the
  /// app holding a password: that is the student's to decide, and it should be
  /// legible at the moment they type it rather than buried in Profile.
  Widget _staySignedIn(L l10n) => MergeSemantics(
    // Merged, so a screen reader says "Stay signed in, on" as one control
    // rather than reading a label and an unlabelled switch beside it.
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _busy ? null : () => setState(() => _stay = !_stay),
      child: SizedBox(
        // A 48dp target, as `docs/design-system.md` asks, around a switch that is shorter.
        height: 48,
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.signInStaySignedIn,
                style: UText.subheadline.copyWith(color: UColor.textSecondary),
              ),
            ),
            const SizedBox(width: USpace.s12),
            UToggle(
              value: _stay,
              onChanged: _busy ? null : (bool on) => setState(() => _stay = on),
            ),
          ],
        ),
      ),
    ),
  );
}
