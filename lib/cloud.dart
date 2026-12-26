import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'palette.dart';

enum LoginAction { signIn, create, resend, forgot, recover }

String authMessage(AuthException e) => switch (e.code) {
  'email_not_confirmed' =>
    'Confirm your email before signing in. You can request a fresh link below.',
  'invalid_credentials' =>
    'Email or password did not match. Try again or reset your password.',
  'over_email_send_rate_limit' ||
  'over_request_rate_limit' => 'Too many requests. Wait before trying again.',
  'email_address_invalid' || 'email_address_not_authorized' => 'The mail service cannot send to this address. Check the email or contact the app owner.',
  'weak_password' => 'Use a stronger password with at least 10 characters.',
  'otp_expired' ||
  'flow_state_expired' => 'The link has expired. Request a new one.',
  _ => 'The request could not be completed. Check your details and try again.',
};

class CloudGate extends StatefulWidget {
  final Widget Function(String?, VoidCallback?) builder;
  const CloudGate({required this.builder, super.key});
  @override
  State<CloudGate> createState() => _CloudGateState();
}

class _CloudGateState extends State<CloudGate> {
  final auth = Supabase.instance.client.auth;
  final email = TextEditingController(), password = TextEditingController();
  late final StreamSubscription<AuthState> subscription;
  LoginAction mode = LoginAction.signIn;
  bool busy = false, guest = false, hidden = true, problem = false;
  String message = '';
  @override
  void initState() {
    super.initState();
    subscription = auth.onAuthStateChange.listen(
      (state) {
        if (!mounted) return;
        setState(() {
          if (state.event == AuthChangeEvent.passwordRecovery) {
            mode = LoginAction.recover;
            guest = false;
          }
          if (state.event == AuthChangeEvent.signedOut) {
            reset();
            email.clear();
          }
          if (state.session != null) {
            password.clear();
            guest = false;
          }
        });
      },
      onError: (Object e) {
        if (mounted)
          setState(() {
            problem = true;
            message = 'This link could not be used. Open it in the original browser or request a new link.';
          });
      },
    );
  }

  @override
  void dispose() {
    subscription.cancel();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void reset([LoginAction next = LoginAction.signIn]) {
    mode = next;
    password.clear();
    hidden = true;
    problem = false;
    message = '';
  }

  Future<void> submit(LoginAction action) async {
    if (busy) return;
    final address = email.text.trim(), secret = password.text;
    if (action != LoginAction.recover &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(address)) {
      setState(() {
        problem = true;
        message = 'Enter a valid email address.';
      });
      return;
    }
    if ((action == LoginAction.create || action == LoginAction.recover) &&
        secret.length < 10) {
      setState(() {
        problem = true;
        message = 'Choose a password of at least 10 characters.';
      });
      return;
    }
    if (action == LoginAction.signIn && secret.isEmpty) {
      setState(() {
        problem = true;
        message = 'Enter your password.';
      });
      return;
    }
    setState(() {
      busy = true;
      problem = false;
      message = '';
    });
    try {
      switch (action) {
        case LoginAction.create:
          await auth.signUp(email: address, password: secret);
          if (!mounted) return;
          reset();
          message = 'Signup request accepted. Check your inbox and spam for a confirmation link. If you already have an account, sign in.';
        case LoginAction.resend:
          await auth.resend(type: OtpType.signup, email: address);
          message = 'Confirmation requested. If this account is waiting for verification, check your inbox and spam.';
        case LoginAction.signIn:
          await auth.signInWithPassword(email: address, password: secret);
        case LoginAction.forgot:
          await auth.resetPasswordForEmail(address);
          if (!mounted) return;
          reset();
          message = 'Reset requested. If an account exists, open the email link in this browser.';
        case LoginAction.recover:
          await auth.updateUser(UserAttributes(password: secret));
          if (!mounted) return;
          reset();
      }
    } on AuthException catch (e) {
      message = authMessage(e);
      problem = true;
    } catch (_) {
      message = 'Could not reach Akesis. Check your connection and retry.';
      problem = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = auth.currentUser?.id;
    final recovery = mode == LoginAction.recover;
    if (id != null && !recovery) return widget.builder(id, null);
    if (guest && !recovery)
      return widget.builder(null, () => setState(() => guest = false));
    final create = mode == LoginAction.create;
    final forgot = mode == LoginAction.forgot;
    final label = recovery
        ? 'Save password'
        : forgot
        ? 'Request reset link'
        : create
        ? 'Create account'
        : 'Sign in';
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 410),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 154,
                      alignment: Alignment.bottomLeft,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        color: panelColor,
                        image: const DecorationImage(
                          image: AssetImage('assets/range.png'),
                          fit: BoxFit.cover,
                          alignment: Alignment(.46, 0),
                          colorFilter: dusk,
                        ),
                      ),
                      child: const Text(
                        'Akesis',
                        style: TextStyle(
                          fontFamily: 'Display',
                          fontSize: 48,
                          height: 1,
                          color: ink,
                          shadows: [Shadow(blurRadius: 18, color: paper)],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (!forgot && !recovery)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: panelColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            for (final option in [
                              LoginAction.signIn,
                              LoginAction.create,
                            ])
                              Expanded(
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    foregroundColor: mode == option
                                        ? ink
                                        : muted,
                                    backgroundColor: mode == option
                                        ? line
                                        : null,
                                  ),
                                  onPressed: busy
                                      ? null
                                      : () => setState(() => reset(option)),
                                  child: Text(
                                    option == LoginAction.signIn
                                        ? 'Sign in'
                                        : 'Create account',
                                  ),
                                ),
                              ),
                          ],
                        ),
                      )
                    else
                      Text(
                        recovery ? 'Set a new password' : 'Reset your password',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    const SizedBox(height: 20),
                    if (!recovery) ...[
                      TextField(
                        enabled: !busy,
                        controller: email,
                        autofillHints: const [AutofillHints.username],
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(
                            Icons.alternate_email_rounded,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (!forgot)
                      TextField(
                        enabled: !busy,
                        controller: password,
                        obscureText: hidden,
                        autocorrect: false,
                        enableSuggestions: false,
                        autofillHints: [
                          create || recovery
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        onSubmitted: (_) => submit(mode),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          helperText: create || recovery
                              ? 'At least 10 characters'
                              : null,
                          prefixIcon: const Icon(
                            Icons.lock_outline_rounded,
                            size: 20,
                          ),
                          suffixIcon: IconButton(
                            tooltip: hidden ? 'Show password' : 'Hide password',
                            onPressed: () => setState(() => hidden = !hidden),
                            icon: Icon(
                              hidden
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 19,
                            ),
                          ),
                        ),
                      ),
                    if (message.isNotEmpty)
                      Semantics(
                        liveRegion: true,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(
                            message,
                            style: TextStyle(color: problem ? rust : green),
                          ),
                        ),
                      ),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: busy ? null : () => submit(mode),
                      child: busy
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(label),
                    ),
                    if (!recovery) ...[
                      if (forgot)
                        TextButton(
                          onPressed: busy ? null : () => setState(reset),
                          child: const Text('Back to sign in'),
                        )
                      else
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => submit(LoginAction.resend),
                              child: const Text('Resend confirmation'),
                            ),
                            if (!create)
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () {
                                        if (kIsWeb) {
                                          setState(
                                            () => reset(LoginAction.forgot),
                                          );
                                        } else {
                                          setState(
                                            () => message = 'For a password reset, open kulkarnisukrut.github.io/Akesis/ in your browser.',
                                          );
                                        }
                                      },
                                child: const Text('Forgot password?'),
                              ),
                          ],
                        ),
                      const Divider(height: 30, color: line),
                      TextButton.icon(
                        onPressed: busy
                            ? null
                            : () => setState(() {
                                reset();
                                email.clear();
                                guest = true;
                              }),
                        icon: const Icon(Icons.phone_iphone, size: 17),
                        label: const Text('Continue on this device'),
                      ),
                      const Text(
                        'Guest entries stay on this device.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 13),
                      ),
                    ] else
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => auth.signOut(scope: SignOutScope.local),
                        child: const Text('Cancel and sign out'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
