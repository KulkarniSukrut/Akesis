import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CloudGate extends StatefulWidget {
  final Widget Function(String?, VoidCallback?) builder;
  const CloudGate({required this.builder, super.key});
  @override
  State<CloudGate> createState() => _CloudGateState();
}

class _CloudGateState extends State<CloudGate> {
  final auth = Supabase.instance.client.auth;
  String email = '', password = '', message = '';
  bool busy = false, guest = false;
  Future<void> submit(bool create) async {
    setState(() => busy = true);
    try {
      if (create) {
        await auth.signUp(email: email.trim(), password: password);
        message = 'Check your email to confirm your account.';
      } else {
        await auth.signInWithPassword(email: email.trim(), password: password);
      }
    } on AuthException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Connection failed. Try again.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: auth.onAuthStateChange,
    builder: (context, _) {
      final id = auth.currentUser?.id;
      if (id != null) {
        password = '';
        message = '';
        return widget.builder(id, null);
      }
      if (guest)
        return widget.builder(null, () => setState(() => guest = false));
      return Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/range.png',
                      height: 116,
                      width: 380,
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Akesis',
                    style: TextStyle(fontFamily: 'Display', fontSize: 52),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    onChanged: (s) => email = s,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    obscureText: true,
                    onChanged: (s) => password = s,
                    decoration: const InputDecoration(labelText: 'Password'),
                  ),
                  Text(message),
                  FilledButton(
                    onPressed: busy ? null : () => submit(false),
                    child: const Text('Sign in'),
                  ),
                  TextButton(
                    onPressed: busy ? null : () => submit(true),
                    child: const Text('Create account'),
                  ),
                  const Divider(),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            guest = true;
                            email = '';
                            password = '';
                            message = '';
                          }),
                    child: const Text('Continue on this device'),
                  ),
                  const Text(
                    'Local and cloud planners are separate.',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
