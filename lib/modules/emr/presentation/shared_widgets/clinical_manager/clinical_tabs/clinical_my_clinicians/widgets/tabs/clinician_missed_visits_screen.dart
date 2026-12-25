import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';

class ClinicianMissedVisitsScreen extends StatefulWidget {
  const ClinicianMissedVisitsScreen({super.key});

  @override
  State<ClinicianMissedVisitsScreen> createState() =>
      _ClinicianMissedVisitsScreenState();
}

class _ClinicianMissedVisitsScreenState
    extends State<ClinicianMissedVisitsScreen> {
  String _selectedFilter = 'Weekly';
  final List<String> _filterOptions = ['Weekly', 'Monthly', 'Yearly'];

  static const List<Map<String, dynamic>> _groups = [
    {
      'dateLabel': '08/05/2024 | Monday',
      'visits': [
        {
          'name': 'Sofia Williams',
          'condition': 'Asthma',
          'time': '9.00-10.00 AM',
          'zone': 'Sacremento',
          'notes':
          'Lorem Ipsum is simply dummy text of the printing and typesetting industry.',
        },
        {
          'name': 'Sofia Williams',
          'condition': 'Asthma',
          'time': '9.00-10.00 AM',
          'zone': 'Sacremento',
          'notes':
          'Lorem Ipsum is simply dummy text of the printing and typesetting industry.',
        },
      ],
    },
    {
      'dateLabel': '08/06/2024 | Tuesday',
      'visits': [
        {
          'name': 'Sofia Williams',
          'condition': 'Asthma',
          'time': '9.00-10.00 AM',
          'zone': 'Sacremento',
          'notes':
          'Lorem Ipsum is simply dummy text of the printing and typesetting industry.',
        },
      ],
    },
    {
      'dateLabel': '08/07/2024 | Wednesday',
      'visits': [
        {
          'name': 'James Wilson',
          'condition': 'Diabetes',
          'time': '11.00-12.00 PM',
          'zone': 'Eastside',
          'notes':
          'Lorem Ipsum is simply dummy text of the printing and typesetting industry.',
        },
        {
          'name': 'Olivia Brown',
          'condition': 'Hypertension',
          'time': '2.00-3.00 PM',
          'zone': 'Northgate',
          'notes':
          'Lorem Ipsum is simply dummy text of the printing and typesetting industry.',
        },
      ],
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppPadding.p80, AppPadding.p0, AppPadding.p80, AppPadding.p20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Filter dropdown ──────────────────────────────────────
          Align(
            alignment: Alignment.centerRight,
            child: _FilterDropdown(
              value: _selectedFilter,
              options: _filterOptions,
              onChanged: (val) => setState(() => _selectedFilter = val!),
            ),
          ),

          const SizedBox(height: AppSize.s12),

          // ── Grouped missed visit list ────────────────────────────
          ScrollConfiguration(
            behavior:
            ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _groups.length,
              itemBuilder: (context, groupIndex) {
                final group = _groups[groupIndex];
                final visits =
                group['visits'] as List<Map<String, dynamic>>;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date header
                    Padding(
                      padding:
                      const EdgeInsets.only(bottom: AppPadding.p10),
                      child: Text(
                        group['dateLabel'] as String,
                        style: TextStyle(
                          fontSize: FontSize.s13,
                          fontWeight: FontWeight.w700,
                          color: ColorManager.darkgrey,
                        ),
                      ),
                    ),

                    // Visit rows — all missed so time is red
                    ...visits.map((visit) => _MissedVisitRow(visit: visit)),

                    const SizedBox(height: AppSize.s16),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Single missed visit row ─────────────────────────────────────────────────
class _MissedVisitRow extends StatelessWidget {
  final Map<String, dynamic> visit;
  const _MissedVisitRow({required this.visit});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppPadding.p8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade300, width: 3),
          left:   BorderSide(color: Colors.grey.shade300, width: 1),
          right:  BorderSide(color: Colors.grey.shade300, width: 1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.p16, vertical: AppPadding.p12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Avatar
            CircleAvatar(
              radius: 22,
              backgroundColor: Colors.grey.shade200,
              child: Icon(Icons.person,
                  size: AppSize.s24, color: Colors.grey.shade500),
            ),

            const SizedBox(width: AppSize.s12),

            // Name + condition
            SizedBox(
              width: 140,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    visit['name'] as String,
                    style: TextStyle(
                      fontSize: FontSize.s12,
                      fontWeight: FontWeight.w600,
                      color: ColorManager.darkgrey,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    visit['condition'] as String,
                    style: TextStyle(
                      fontSize: FontSize.s11,
                      color: ColorManager.grey,
                    ),
                  ),
                ],
              ),
            ),

            // Time — always red for missed
            Expanded(
              flex: 2,
              child: Text(
                visit['time'] as String,
                style: TextStyle(
                  fontSize: FontSize.s12,
                  fontWeight: FontWeight.w600,
                  color: ColorManager.red,
                ),
              ),
            ),

            // Zone
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Zone:',
                    style: TextStyle(
                      fontSize: FontSize.s11,
                      color: ColorManager.grey,
                    ),
                  ),
                  Text(
                    visit['zone'] as String,
                    style: TextStyle(
                      fontSize: FontSize.s12,
                      fontWeight: FontWeight.w700,
                      color: ColorManager.darkgrey,
                    ),
                  ),
                ],
              ),
            ),

            // Notes
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notes:',
                    style: TextStyle(
                      fontSize: FontSize.s11,
                      color: ColorManager.grey,
                    ),
                  ),
                  Text(
                    visit['notes'] as String,
                    style: TextStyle(
                      fontSize: FontSize.s11,
                      color: ColorManager.darkgrey,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Filter dropdown widget ──────────────────────────────────────────────────
class _FilterDropdown extends StatelessWidget {
  final String value;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  const _FilterDropdown({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSize.s32,
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSize.s6),
        border: Border.all(color: const Color(0xFFDDDDDD)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          style: TextStyle(
            fontSize: FontSize.s12,
            color: ColorManager.darkgrey,
          ),
          icon: const Icon(Icons.keyboard_arrow_down, size: 18),
          items: options
              .map((o) => DropdownMenuItem(value: o, child: Text(o)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}