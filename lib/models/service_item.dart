import 'package:flutter/material.dart';

class ServiceItem {
  final String id;
  final String name;
  final String url;
  final String category;
  final bool isPinned;
  final int? latencyMs;
  final bool isOnline;
  final bool isChecking;

  static const List<String> categories = [
    'Dev Tools',
    'Notes',
    'Hosting',
    'Custom',
  ];

  const ServiceItem({
    required this.id,
    required this.name,
    required this.url,
    required this.category,
    this.isPinned = true,
    this.latencyMs,
    this.isOnline = false,
    this.isChecking = true,
  });

  factory ServiceItem.fromMap(Map<String, dynamic> map) {
    return ServiceItem(
      id: map['id'] as String,
      name: map['name'] as String,
      url: map['url'] as String,
      category: (map['category'] as String?) ?? 'Custom',
      isPinned: (map['is_pinned'] as bool?) ?? true,
    );
  }

  ServiceItem copyWith({
    String? name,
    String? url,
    String? category,
    bool? isPinned,
    int? latencyMs,
    bool? isOnline,
    bool? isChecking,
    bool clearLatency = false,
  }) {
    return ServiceItem(
      id: id,
      name: name ?? this.name,
      url: url ?? this.url,
      category: category ?? this.category,
      isPinned: isPinned ?? this.isPinned,
      latencyMs: clearLatency ? null : (latencyMs ?? this.latencyMs),
      isOnline: isOnline ?? this.isOnline,
      isChecking: isChecking ?? this.isChecking,
    );
  }

  IconData get icon => switch (category) {
        'Dev Tools' => Icons.shield_outlined,
        'Notes' => Icons.description_outlined,
        'Hosting' => Icons.language,
        _ => Icons.apps,
      };
}
