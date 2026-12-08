import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';

/// Help, FAQ & Terms Screen (`Screen 13B`) synchronized with `help.component.ts`.
class HelpTermsScreen extends StatelessWidget {
  const HelpTermsScreen({super.key});

  static const _faqs = [
    (
      'How does the 6-digit Completion OTP work?',
      'When your assigned operative taps "Start Collection", a unique 6-digit OTP appears privately on your ticket screen and in your inbox. Share the OTP ONLY after inspecting that the waste has been cleared cleanly.',
    ),
    (
      'When do I receive the 500m Proximity Alert?',
      'While an operative is On Duty and navigating toward your geocoded pickup pin, SmartWaste calculates live distance and automatically sends one "Operative Nearby" notification as soon as they are within 500 meters.',
    ),
    (
      'What are the SLA response windows by priority?',
      'High priority pickups target resolution within 2 hours, Medium within 8 hours, and Low within 24 hours. Tickets exceeding SLA automatically display an overdue badge for dispatch escalation.',
    ),
    (
      'How does Personal Hire differ from a Waste Report?',
      'Waste Reports dispatch an available civic zone operative for collection. Hire Worker lets you book a dedicated specialist for private yard, bulk, or post-event cleanups on a scheduled date and slot.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const SectionHeader(
          title: 'Help & Frequently Asked Questions',
          subtitle: 'Guides for verified pickups, live GPS, and SLA response rules',
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(
            children: _faqs.map((faq) {
              return ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 6),
                title: Text(faq.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
                    child: Text(faq.$2, style: TextStyle(fontSize: 13.5, color: p.mutedFg, height: 1.45)),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 18),
        const SectionHeader(title: 'Service Terms & Privacy Summary'),
        const SizedBox(height: 10),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('1. Verification Photos & GPS Privacy', style: TextStyle(fontWeight: FontWeight.w800, color: p.fg)),
              const SizedBox(height: 4),
              Text(
                'Worker GPS coordinates are shared solely with authorized requesters of active tickets and Municipal Admins, and automatically expire after 2 minutes off-duty.',
                style: TextStyle(fontSize: 13, color: p.mutedFg, height: 1.4),
              ),
              const SizedBox(height: 12),
              Text('2. Authentic Reporting', style: TextStyle(fontWeight: FontWeight.w800, color: p.fg)),
              const SizedBox(height: 4),
              Text(
                'Before and after cleanup photos must stay under 2 MB (JPEG, PNG, or WebP) and remain scoped to the civic collection ticket audit log.',
                style: TextStyle(fontSize: 13, color: p.mutedFg, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
