import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/client.dart';
import '../texts.dart';
import '../theme.dart';
import '../widgets/common.dart';

class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Image.asset('assets/logo.png', width: 32, excludeFromSemantics: true),
      const SizedBox(width: 10),
      const Text('MessageSafe', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
    ],
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  Object? _error;
  bool _busy = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<Api>().signIn(_username.text.trim(), _password.text); // on success, main.dart shows the app
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    final server = context.select((Api api) => api.server);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: Logo()),
                  const SizedBox(height: 28),
                  Semantics(header: true, child: Text(t.signIn, style: style.headlineSmall)),
                  const SizedBox(height: 6),
                  Text(t.signInText, style: const TextStyle(color: AppColors.soft)),
                  const SizedBox(height: 22),
                  TextField(
                    controller: _username,
                    autofillHints: const [AutofillHints.username],
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: t.username, fillColor: Colors.white),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    onSubmitted: (_) => _signIn(),
                    decoration: InputDecoration(labelText: t.password, fillColor: Colors.white),
                  ),
                  const SizedBox(height: 14),
                  if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 14), child: Problem(_error)),
                  FilledButton(
                    onPressed: _busy ? null : _signIn,
                    child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)) : Text(t.signIn),
                  ),
                  const SizedBox(height: 20),
                  Text(t.accounts, style: style.bodySmall),
                  Row(
                    children: [
                      Flexible(child: Text('${t.server}: $server', style: style.bodySmall)),
                      TextButton(
                        onPressed: () => showDialog<void>(context: context, builder: (_) => _ServerDialog(server)),
                        child: Text(t.change),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ServerDialog extends StatefulWidget {
  const _ServerDialog(this.server);
  final String server;

  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<_ServerDialog> {
  late final _address = TextEditingController(text: widget.server);
  bool _unsafe = false;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final address = _address.text.trim();
    if (!Api.isSafeServer(address)) return setState(() => _unsafe = true);
    await context.read<Api>().changeServer(address);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AlertDialog(
      backgroundColor: Colors.white,
      title: Text(t.serverTitle, style: Theme.of(context).textTheme.titleLarge),
      content: TextField(
        controller: _address,
        keyboardType: TextInputType.url,
        autocorrect: false,
        decoration: InputDecoration(helperText: t.serverHelp, helperMaxLines: 3, errorText: _unsafe ? t.serverUnsafe : null, errorMaxLines: 3),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        TextButton(onPressed: _save, child: Text(t.save)),
      ],
    );
  }
}
