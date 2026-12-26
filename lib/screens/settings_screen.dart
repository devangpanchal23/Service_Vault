import 'package:flutter/material.dart';
import '../config/supabase_config.dart';

class SettingsScreen extends StatelessWidget {
  final bool appLockEnabled;
  final bool biometricsAvailable;
  final int serviceCount;
  final ValueChanged<bool> onToggleAppLock;
  final VoidCallback onTestAuth;
  final VoidCallback onRefreshAll;

  const SettingsScreen({
    super.key,
    required this.appLockEnabled,
    required this.biometricsAvailable,
    required this.serviceCount,
    required this.onToggleAppLock,
    required this.onTestAuth,
    required this.onRefreshAll,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        children: [
          const Text(
            'Settings',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 24),
          const _SectionLabel('SECURITY'),
          const SizedBox(height: 8),
          _SettingsCard(
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                secondary: const Icon(Icons.fingerprint, color: Colors.white),
                title: const Text('App Lock (Biometric / PIN)'),
                subtitle: Text(
                  biometricsAvailable
                      ? 'Require device unlock when opening Service Vault'
                      : 'No fingerprint or device lock detected on this phone',
                  style: const TextStyle(color: Color(0xFF888888), fontSize: 12),
                ),
                value: appLockEnabled,
                onChanged: biometricsAvailable ? onToggleAppLock : null,
              ),
              const Divider(color: Color(0xFF262626), height: 1),
              ListTile(
                leading: const Icon(Icons.verified_user_outlined),
                title: const Text('Test Unlock Prompt'),
                trailing: const Icon(Icons.chevron_right, color: Color(0xFF666666)),
                onTap: biometricsAvailable ? onTestAuth : null,
              ),
            ],
          ),
          const SizedBox(height: 24),
          const _SectionLabel('DATA & SYNC'),
          const SizedBox(height: 8),
          _SettingsCard(
            children: [
              ListTile(
                leading: const Icon(Icons.storage_outlined),
                title: const Text('Supabase Schema'),
                subtitle: Text(
                  '${SupabaseConfig.schema}.${SupabaseConfig.table}',
                  style: const TextStyle(color: Color(0xFF888888), fontSize: 12),
                ),
                trailing: Text(
                  '$serviceCount items',
                  style: const TextStyle(color: Color(0xFF22C55E), fontSize: 12),
                ),
              ),
              const Divider(color: Color(0xFF262626), height: 1),
              ListTile(
                leading: const Icon(Icons.sync),
                title: const Text('Re-sync & Ping All Services'),
                trailing: const Icon(Icons.chevron_right, color: Color(0xFF666666)),
                onTap: onRefreshAll,
              ),
            ],
          ),
          const SizedBox(height: 24),
          const _SectionLabel('ABOUT'),
          const SizedBox(height: 8),
          const _SettingsCard(
            children: [
              ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Service Vault'),
                subtitle: Text(
                  'Personal launcher • v1.0.0',
                  style: TextStyle(color: Color(0xFF888888), fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFF666666),
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF262626)),
      ),
      child: Column(children: children),
    );
  }
}
