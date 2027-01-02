/// The signed-in user, their devices, privacy, and deleting everything.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/client.dart';
import '../api/endpoints.dart';
import '../texts.dart';
import '../theme.dart';
import '../widgets/analysis.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _version = 0;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    final api = context.watch<Api>();
    final user = api.user;
    if (user == null) return const SizedBox.shrink();
    return Load(
      reloadOn: _version,
      load: api.devices,
      builder: (context, devices) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Semantics(header: true, child: Text(user.name, style: style.headlineSmall)),
            Section(
              children: [
                FactRow(t.username, user.username),
                FactRow(t.roleName, t.role(user.role)),
                FactRow(t.server, Uri.parse(api.server).authority),
                FactRow(t.encrypted, t.isEncrypted(api.server.startsWith('https:'))),
                const SizedBox(height: 10),
                SizedBox(width: double.infinity, child: WorkButton(label: t.signOut, icon: Icons.logout, primary: false, onPressed: api.signOut)),
              ],
            ),
            Section(
              title: t.devices,
              children: [
                for (final device in devices)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [Text(t.client(device.client), style: style.titleSmall), Text(t.since(shortDate(device.since)), style: style.bodySmall)],
                          ),
                        ),
                        if (device.current)
                          Text(t.thisDevice, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.low))
                        else
                          TextButton(
                            onPressed: () async {
                              try {
                                await api.signOutDevice(device.id);
                                if (mounted) setState(() => _version++);
                              } on ApiError catch (error) {
                                if (context.mounted) say(context, t.problem(error));
                              }
                            },
                            child: Text(t.signOut),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
            Section(title: t.privacy, children: [for (final fact in t.privacyFacts) Bullet(fact)]),
            Section(
              title: t.yourData,
              children: [
                Text(t.deleteDataText, style: style.bodySmall),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: WorkButton(
                    label: t.deleteData,
                    icon: Icons.delete_outline,
                    primary: false,
                    danger: true,
                    ask: () => confirm(context, title: t.deleteDataTitle, text: t.deleteDataText, action: t.deleteData),
                    onPressed: () async {
                      final deleted = await api.deleteMyData();
                      if (context.mounted) say(context, t.dataDeleted(deleted.cases, deleted.runs));
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
