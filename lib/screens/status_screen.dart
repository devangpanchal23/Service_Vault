import 'package:flutter/material.dart';
import '../models/service_item.dart';
import '../widgets/service_card.dart';

class StatusScreen extends StatelessWidget {
  final List<ServiceItem> services;
  final Future<void> Function() onPingAll;
  final void Function(ServiceItem) onTapService;
  final void Function(ServiceItem) onLongPressService;

  const StatusScreen({
    super.key,
    required this.services,
    required this.onPingAll,
    required this.onTapService,
    required this.onLongPressService,
  });

  @override
  Widget build(BuildContext context) {
    final onlineCount = services.where((s) => s.isOnline && !s.isChecking).length;
    final downCount = services.where((s) => !s.isOnline && !s.isChecking).length;
    final latencies = services
        .where((s) => s.isOnline && s.latencyMs != null)
        .map((s) => s.latencyMs!)
        .toList();
    final avgLatency = latencies.isEmpty
        ? null
        : (latencies.reduce((a, b) => a + b) / latencies.length).round();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: onPingAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Status',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                FilledButton.icon(
                  onPressed: onPingAll,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text(
                    'Ping All',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Online',
                    value: '$onlineCount',
                    accent: const Color(0xFF22C55E),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'Down',
                    value: '$downCount',
                    accent: Colors.redAccent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'Avg Ping',
                    value: avgLatency == null ? '--' : '${avgLatency}ms',
                    accent: const Color(0xFFEAB308),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'ENDPOINTS',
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
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _StatCard({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF262626)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF888888), fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
