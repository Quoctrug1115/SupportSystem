import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'api/client.dart';
import 'screens/cases.dart';
import 'screens/home.dart';
import 'screens/login.dart';
import 'screens/profile.dart';
import 'screens/replay.dart';
import 'texts.dart';
import 'theme.dart';
import 'widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MessageSafeApp(Api()..start()));
}

class MessageSafeApp extends StatelessWidget {
  const MessageSafeApp(this.api, {super.key});
  final Api api;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: api),
        ChangeNotifierProvider(create: (_) => LanguageSettings()),
      ],
      builder: (context, _) {
        final (ready, username) = context.select((Api api) => (api.ready, api.user?.username));
        return MaterialApp(
          // A new key for every user: nothing that the last user opened stays on the screen or in memory.
          key: ValueKey(username),
          title: 'MessageSafe',
          theme: appTheme(),
          debugShowCheckedModeBanner: false,
          // A tap outside a text field closes the keyboard. Otherwise it would open again when the user comes back to the page.
          builder: (context, child) => Actions(
            actions: {
              EditableTextTapOutsideIntent: CallbackAction<EditableTextTapOutsideIntent>(
                onInvoke: (intent) {
                  intent.focusNode.unfocus();
                  return null;
                },
              ),
            },
            child: child!,
          ),
          home: !ready ? const Scaffold(body: Center(child: CircularProgressIndicator())) : (username == null ? const LoginScreen() : const Shell()),
        );
      },
    );
  }
}

/// The four tabs.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  static const _home = 0, _cases = 1;
  static const _screens = [HomeScreen(), CasesScreen(), ReplayScreen(), ProfileScreen()];

  int _tab = _home;
  final _opened = {_home}; // a tab loads its data when it is opened for the first time
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Cases may have changed in the web app in the meantime.
    _lifecycle = AppLifecycleListener(onResume: () => context.read<Api>().casesChanged());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _open(int tab) {
    if (tab == _cases) context.read<Api>().casesChanged();
    setState(() {
      _tab = tab;
      _opened.add(tab);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      appBar: AppBar(title: const Logo(), actions: [Padding(padding: const EdgeInsets.only(right: 16), child: Tag.demo(t))]),
      body: IndexedStack(
        index: _tab,
        children: [for (final (i, screen) in _screens.indexed) _opened.contains(i) ? screen : const SizedBox.shrink()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _open,
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), label: t.home),
          NavigationDestination(icon: const Icon(Icons.folder_outlined), label: t.cases),
          NavigationDestination(icon: const Icon(Icons.play_circle_outline), label: t.replay),
          NavigationDestination(icon: const Icon(Icons.person_outline), label: t.profile),
        ],
      ),
    );
  }
}
