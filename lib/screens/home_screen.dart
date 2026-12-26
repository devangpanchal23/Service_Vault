import 'package:flutter/material.dart';
import '../models/service_item.dart';
import '../widgets/service_card.dart';

class HomeScreen extends StatelessWidget {
  final List<ServiceItem> services;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onRefresh;
  final void Function(ServiceItem) onTapService;
  final void Function(ServiceItem) onLongPressService;

  const HomeScreen({
    super.key,
    required this.services,
    required this.isLoading,
    required this.errorMessage,
    required this.onRefresh,
    required this.onTapService,
    required this.onLongPressService,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
          children: [
            const Text(
              'Service Vault',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${services.length} services synced with Supabase',
              style: const TextStyle(color: Color(0xFF888888), fontSize: 14),
            ),
            const SizedBox(height: 24),
            if (isLoading)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Text(
                  'Error loading services:\n$errorMessage',
                  style: const TextStyle(color: Colors.redAccent),
                ),
              )
            else if (services.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(
                  child: Text(
                    'No services yet. Tap + to add one.',
                    style: TextStyle(color: Color(0xFF888888)),
                  ),
                ),
              )
            else ...[
              const Text(
                'SERVICES (LONG-PRESS FOR OPTIONS)',
                style: TextStyle(
                  color: Color(0xFF666666),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              ...services.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ServiceCard(
                    service: s,
                    onTap: () => onTapService(s),
                    onLongPress: () => onLongPressService(s),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
