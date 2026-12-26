import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config/supabase_config.dart';
import 'models/service_item.dart';
import 'screens/home_screen.dart';
import 'screens/services_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/status_screen.dart';
import 'screens/webview_screen.dart';
import 'widgets/service_form_sheet.dart';

const _appLockPrefKey = 'app_lock_enabled';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.publishableKey,
  );

  runApp(const ServiceVaultApp());
}

SupabaseClient get _db => Supabase.instance.client;

class ServiceVaultApp extends StatelessWidget {
  const ServiceVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Service Vault',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFFFFFF),
          surface: Color(0xFF141414),
          onSurface: Color(0xFFFAFAFA),
        ),
      ),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final LocalAuthentication _auth = LocalAuthentication();

  int _selectedIndex = 0;
  bool _isLoading = true;
  String? _errorMessage;
  List<ServiceItem> _services = [];

  bool _appLockEnabled = false;
  bool _biometricsAvailable = false;
  bool _isLocked = false;
  bool _checkingLock = true;

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
      validateStatus: (status) => status != null && status < 500,
    ),
  );

  @override
  void initState() {
    super.initState();
    _initSecurity();
    _fetchServices();
  }

  Future<void> _initSecurity() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_appLockPrefKey) ?? false;
    bool supported = false;
    try {
      supported = await _auth.isDeviceSupported();
    } catch (_) {
      supported = false;
    }

    if (!mounted) return;
    setState(() {
      _biometricsAvailable = supported;
      _appLockEnabled = enabled && supported;
      _isLocked = _appLockEnabled;
      _checkingLock = false;
    });

    if (_isLocked) {
      await _promptUnlock();
    }
  }

  Future<bool> _authenticate({String reason = 'Unlock Service Vault'}) async {
    try {
      return await _auth.authenticate(localizedReason: reason);
    } catch (_) {
      return false;
    }
  }

  Future<void> _promptUnlock() async {
    final ok = await _authenticate();
    if (!mounted) return;
    if (ok) {
      setState(() => _isLocked = false);
    }
  }

  Future<void> _toggleAppLock(bool value) async {
    if (value) {
      final ok = await _authenticate(reason: 'Verify identity to enable App Lock');
      if (!ok) return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_appLockPrefKey, value);
    if (!mounted) return;
    setState(() => _appLockEnabled = value);
  }

  String _normalizeUrl(String url) {
    return url.startsWith('http://') || url.startsWith('https://')
        ? url
        : 'https://$url';
  }

  Future<void> _fetchServices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final rows = await _db
          .schema(SupabaseConfig.schema)
          .from(SupabaseConfig.table)
          .select()
          .order('created_at', ascending: true);

      final items = (rows as List)
          .map((row) => ServiceItem.fromMap(row as Map<String, dynamic>))
          .toList();

      if (!mounted) return;
      setState(() {
        _services = items;
        _isLoading = false;
      });

      await _pingAllServices();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _pingAllServices() async {
    setState(() {
      _services = _services.map((s) => s.copyWith(isChecking: true)).toList();
    });
    await Future.wait(_services.map(_pingSingleService));
  }

  Future<void> _pingSingleService(ServiceItem service) async {
    final stopwatch = Stopwatch()..start();
    try {
      await _dio.get(service.url);
      stopwatch.stop();
      if (!mounted) return;
      setState(() {
        final idx = _services.indexWhere((s) => s.id == service.id);
        if (idx != -1) {
          _services[idx] = _services[idx].copyWith(
            latencyMs: stopwatch.elapsedMilliseconds,
            isOnline: true,
            isChecking: false,
          );
        }
      });
    } catch (_) {
      stopwatch.stop();
      if (!mounted) return;
      setState(() {
        final idx = _services.indexWhere((s) => s.id == service.id);
        if (idx != -1) {
          _services[idx] = _services[idx].copyWith(
            clearLatency: true,
            isOnline: false,
            isChecking: false,
          );
        }
      });
    }
  }

  Future<void> _addService(String name, String url, String category) async {
    final inserted = await _db
        .schema(SupabaseConfig.schema)
        .from(SupabaseConfig.table)
        .insert({
          'name': name,
          'url': _normalizeUrl(url),
          'category': category,
        })
        .select()
        .single();

    final newItem = ServiceItem.fromMap(inserted);
    if (!mounted) return;
    setState(() => _services.add(newItem));
    await _pingSingleService(newItem);
  }

  Future<void> _updateService(
    ServiceItem service,
    String name,
    String url,
    String category,
  ) async {
    final normalized = _normalizeUrl(url);
    await _db
        .schema(SupabaseConfig.schema)
        .from(SupabaseConfig.table)
        .update({
          'name': name,
          'url': normalized,
          'category': category,
        })
        .eq('id', service.id);

    if (!mounted) return;
    final idx = _services.indexWhere((s) => s.id == service.id);
    if (idx != -1) {
      final updated = _services[idx].copyWith(
        name: name,
        url: normalized,
        category: category,
        isChecking: true,
      );
      setState(() => _services[idx] = updated);
      await _pingSingleService(updated);
    }
  }

  Future<void> _deleteService(ServiceItem service) async {
    await _db
        .schema(SupabaseConfig.schema)
        .from(SupabaseConfig.table)
        .delete()
        .eq('id', service.id);

    if (!mounted) return;
    setState(() => _services.removeWhere((s) => s.id == service.id));
  }

  void _openInAppWebView(ServiceItem service) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceWebViewScreen(service: service),
      ),
    );
  }

  void _showServiceActions(ServiceItem service) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141414),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Row(
                  children: [
                    Icon(service.icon, size: 20, color: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        service.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: Color(0xFF262626), height: 1),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit service'),
                onTap: () {
                  Navigator.pop(ctx);
                  showServiceFormSheet(
                    context: context,
                    existing: service,
                    onSave: (name, url, cat) =>
                        _updateService(service, name, url, cat),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.open_in_new),
                title: const Text('Open in external browser'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await launchUrl(
                    Uri.parse(service.url),
                    mode: LaunchMode.externalApplication,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: const Text(
                  'Delete service',
                  style: TextStyle(color: Colors.redAccent),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (dCtx) => AlertDialog(
                      backgroundColor: const Color(0xFF141414),
                      title: Text('Remove ${service.name}?'),
                      content: const Text('This will delete it from Supabase.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dCtx, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                          ),
                          onPressed: () => Navigator.pop(dCtx, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) await _deleteService(service);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingLock) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_isLocked) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 52, color: Colors.white),
                  const SizedBox(height: 16),
                  const Text(
                    'Service Vault Locked',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Authenticate to access your services.',
                    style: TextStyle(color: Color(0xFF888888), fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _promptUnlock,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.fingerprint),
                    label: const Text(
                      'Unlock',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final pages = [
      HomeScreen(
        services: _services,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onRefresh: _fetchServices,
        onTapService: _openInAppWebView,
        onLongPressService: _showServiceActions,
      ),
      ServicesScreen(
        services: _services,
        onTapService: _openInAppWebView,
        onLongPressService: _showServiceActions,
      ),
      StatusScreen(
        services: _services,
        onPingAll: _pingAllServices,
        onTapService: _openInAppWebView,
        onLongPressService: _showServiceActions,
      ),
      SettingsScreen(
        appLockEnabled: _appLockEnabled,
        biometricsAvailable: _biometricsAvailable,
        serviceCount: _services.length,
        onToggleAppLock: _toggleAppLock,
        onTestAuth: () async {
          final ok = await _authenticate(reason: 'Test Service Vault unlock');
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(ok ? 'Verification succeeded' : 'Verification canceled'),
            ),
          );
        },
        onRefreshAll: () {
          _fetchServices();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Re-syncing and pinging services...')),
          );
        },
      ),
    ];

    return Scaffold(
      body: pages[_selectedIndex],
      floatingActionButton: _selectedIndex == 0 || _selectedIndex == 1
          ? FloatingActionButton(
              onPressed: () => showServiceFormSheet(
                context: context,
                onSave: _addService,
              ),
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF111111),
        indicatorColor: const Color(0xFF262626),
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Services',
          ),
          NavigationDestination(
            icon: Icon(Icons.monitor_heart_outlined),
            label: 'Status',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
