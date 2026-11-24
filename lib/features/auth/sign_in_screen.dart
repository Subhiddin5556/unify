import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/repository.dart';
import '../../design/components/buttons.dart';
import '../../design/components/text_field.dart';
import '../../design/components/toggle.dart';
import '../../design/haptics.dart';
import '../../design/icons.dart';
import '../../design/logo.dart';
import '../../design/motion.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../l10n/app_localizations.dart';
import 'consent_line.dart';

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

  /// What is wrong, under the field it is wrong about. The portal says which
  /// of the two it refused — a username it has never heard of comes back 404
  /// and a wrong password 401 — so the screen can point at one field rather
  /// than leaving a student to guess which half to retype.
  String? _usernameError;
  String? _passwordError;

  /// For what is wrong with neither field: no connection, or Unify's own
  /// problem. Sits above the button, where a message about the whole form
  /// belongs.
  String? _formError;

  /// Whether [_formError] is about something the student typed.
  ///
  /// A wrong password is red text: it is theirs to fix, and red is how this
  /// app says so. A portal that will not answer is not — and shown in the
  /// same red, in the same place, it reads as one more thing they got wrong,
  /// which is what sent people hunting for a typo during an outage. The same
  /// sentence in a quiet tinted notice says "wait, don't retype".
  bool _formErrorIsMine = true;

  /// A last line under the spinner.
  ///
  /// Every layer below this one is already bounded — `PortalClient` gives
  /// signing in a 30-second budget and does not retry a timeout — so this is
  /// not the timeout a student normally meets. It is the guarantee that
  /// nothing *below* the network can strand the button: a platform channel
  /// that never answers, a keystore that hangs. Longer than the network
  /// budget on purpose, so the layer that knows what went wrong is the one
  /// that gets to say it.
  static const Duration _watchdog = Duration(seconds: 35);

  /// On by default: the portal expires tokens on its own schedule and has no
  /// refresh call, so off means being asked to sign in again every few days.
  bool _stay = true;

  @override
  void initState() {
    super.initState();
    _username.addListener(_onUsernameTyped);
    _password.addListener(_onPasswordTyped);
  }

  @override
  void dispose() {
    _username
      ..removeListener(_onUsernameTyped)
      ..dispose();
    _password
      ..removeListener(_onPasswordTyped)
      ..dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  /// Each field clears its own message the moment it is touched.
  ///
  /// Only its own: clearing both would wipe "Incorrect password" off the
  /// screen while somebody is correcting a username, which is the one piece
  /// of information they still need. The form-level message goes with either,
  /// because a connection failure is about the attempt rather than the field.
  void _onUsernameTyped() {
    if (_usernameError != null || _formError != null) {
      setState(() {
        _usernameError = null;
        _formError = null;
      });
    }
  }

  void _onPasswordTyped() {
    if (_passwordError != null || _formError != null) {
      setState(() {
        _passwordError = null;
        _formError = null;
      });
    }
  }

  Future<void> _submit() async {
    // One attempt at a time. The button is already disabled while busy; this
    // also covers the keyboard's Go key, which can be pressed on a field the
    // button cannot speak for.
    if (_busy) {
      return;
    }
    // Read before the await: the words are needed on the far side of the
    // round trip, and a BuildContext must not be used across one.
    final L l10n = L.of(context);

    // Checked here, before anything is sent. An empty field is not a question
    // for the portal, and asking it costs a round trip to be told what the
    // phone already knew.
    final String username = _username.text.trim();
    final String password = _password.text;
    if (username.isEmpty || password.isEmpty) {
      UHaptics.error();
      setState(() {
        _usernameError = username.isEmpty ? l10n.signInEnterUsername : null;
        _passwordError = password.isEmpty ? l10n.signInEnterPassword : null;
        _formError = null;
      });
      return;
    }

    // The keyboard goes down before the request, not during it.
    //
    // **This is the freeze.** The fields used to be disabled for the length of
    // the request, while one of them held focus: disabling a focused
    // `CupertinoTextField` tears down its text input connection, and
    // re-enabling it does not bring the keyboard back, because the focus node
    // never lost focus and so no focus change fires to reopen one. The error
    // appeared, the button came back — and the boxes could not be typed into
    // again, which from the outside is an app that has to be killed from
    // recent apps. Letting go of focus here is a change the framework can
    // see; the fields now stay enabled throughout.
    FocusManager.instance.primaryFocus?.unfocus();
    UHaptics.light();
    setState(() {
      _busy = true;
      _usernameError = null;
      _passwordError = null;
      _formError = null;
    });

    final SignInResult result;
    try {
      result = await ref
          .read(sessionProvider.notifier)
          .signIn(username: username, password: password, staySignedIn: _stay)
          .timeout(_watchdog);
    } on TimeoutException {
      // Nothing below answered at all. Reads as a connection problem, because
      // from where the student is sitting that is what it is.
      _fail(form: l10n.signInOffline);
      return;
    } on Object {
      // A platform channel giving way — a keystore that refuses, a plugin
      // that is not there. Unify's problem, not theirs.
      _fail(form: l10n.signInBlocked);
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
        setState(() => _busy = false);
        // And this is where Android asks about notifications: one system
        // dialog, at the moment a student has just chosen to be here. There is
        // no screen of Unify's own in front of it any more.
        //
        // Asked for, not waited on. This used to be awaited before the button
        // was released, which made a plugin that does not answer — no
        // notification support, a channel that goes quiet — into a sign-in
        // the portal had already granted, stuck behind a spinner. The dialog
        // is raised either way; the student simply meets it over the
        // timetable rather than over this screen.
        unawaited(_askAboutNotifications(l10n));
        widget.onSignedIn?.call();
      case SignInUnknownUser():
        _fail(username: l10n.signInNoSuchUser);
      case SignInRejected():
        _fail(password: l10n.signInWrongPassword);
      case SignInUnavailable(offline: final bool offline):
        _fail(
          form: offline ? l10n.signInOffline : l10n.signInPortalSilent,
          mine: false,
        );
      case SignInBlocked():
        _fail(form: l10n.signInBlocked, mine: false);
      case SignInNoKey():
        _fail(form: l10n.signInNoKey, mine: false);
    }
  }

  /// Raises the system notification prompt, and never reports a problem.
  ///
  /// Notifications are worth asking about once and worth nothing compared to
  /// a sign-in that has just succeeded, so every way this can fail ends here.
  Future<void> _askAboutNotifications(L l10n) async {
    try {
      await ref.read(notificationServiceProvider).askToNotify(l10n);
    } on Object {
      // A phone with no notification support is not a failed login.
    }
  }

  /// Stops the spinner and says what went wrong, under the field it is about.
  ///
  /// Every way out of [_submit] that is not a successful sign-in comes through
  /// here, which is what makes "the button always stops spinning" one line to
  /// check rather than six.
  void _fail({
    String? username,
    String? password,
    String? form,
    bool mine = true,
  }) {
    if (!mounted) {
      return;
    }
    UHaptics.error();
    setState(() {
      _busy = false;
      _usernameError = username;
      _passwordError = password;
      _formError = form;
      _formErrorIsMine = mine;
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
        // Nothing under the heading any more. It used to name the account to
        // use — "the same username and password as the student portal" — which
        // is true, and is the sentence App Review reads as an app asking for
        // somebody else's credentials. The fields are labelled Username and
        // Password and the app has no account of its own, so there is nothing
        // left for a subtitle to clear up.
        SizedBox(height: keyboardUp ? USpace.s16 : USpace.s24),
        // `enabled` is deliberately left alone. Disabling these two for the
        // length of the request is what used to strand the keyboard — see
        // [_submit]. Nothing is gained by it either: the request has already
        // taken the text it is going to send, and typing into a field while
        // waiting is harmless.
        UTextField(
          controller: _username,
          label: l10n.signInUsername,
          textCapitalization: TextCapitalization.none,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
          errorText: _usernameError,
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
          errorText: _passwordError,
          autofillHints: const <String>[AutofillHints.password],
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: USpace.s8),
        _staySignedIn(l10n),
        // Only for what belongs to neither field. It used to be the only
        // error on the screen, inside a fixed 32px box that clipped anything
        // reaching a second line — which the connection message does on a
        // narrow phone.
        if (_formError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: USpace.s12),
            child: Semantics(
              liveRegion: true,
              child: _formErrorIsMine
                  ? Text(
                      _formError!,
                      style: UText.footnote.copyWith(color: UColor.danger),
                    )
                  : _NotYourFault(message: _formError!),
            ),
          ),
        UPrimaryButton(
          label: l10n.signInAction,
          busy: _busy,
          // Live whenever a request is not already in flight, empty fields
          // included: [_submit] checks those and says which one to fill in.
          // A button that greys itself out can only refuse silently, which
          // leaves somebody who has missed a field with nothing to go on.
          onPressed: _busy ? null : _submit,
        ),
        // Under the button, because the button is what agrees to it. See
        // [SignInConsent]: no checkbox, and the two links are blue and
        // underlined.
        const SizedBox(height: USpace.s16),
        const SignInConsent(),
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
        // A 48dp target, as the design system asks, around a switch that is shorter.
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

/// A failure that is nobody's doing: the network, or the portal.
///
/// Tinted rather than red, with the offline mark beside it — the chip
/// treatment the design system describes, in the brand's blue because
/// blue is the app's word for information. Red here would be the fourth red
/// thing on a screen whose other three mean "you typed this wrong".
class _NotYourFault extends StatelessWidget {
  const _NotYourFault({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: UColor.tint(UColor.next),
      shape: USquircle.border(URadius.chip),
    ),
    child: Padding(
      padding: const EdgeInsets.all(USpace.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(UIcons.offline, size: 18, color: UColor.next),
          const SizedBox(width: USpace.s8),
          Expanded(
            child: Text(
              message,
              style: UText.footnote.copyWith(color: UColor.textPrimary),
            ),
          ),
        ],
      ),
    ),
  );
}
