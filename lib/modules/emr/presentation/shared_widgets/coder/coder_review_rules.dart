import 'package:flutter/material.dart';

/// Statuses at which the server no longer lets the coder act: coded and with
/// QA, back with the clinician, or finished.
const _coderCannotAct = {
  'UNDER_QA_REVIEW',
  'SENT_FOR_CORRECTION',
  'CORRECTED',
  'CODER_SENT_FOR_CORRECTION',
  'COMPLETED',
  'F2F_NEEDED',
  'ACCEPTABLE_PDX_NEEDED',
};

/// Whether "Mark as coded" and "Send back" apply to a form in [status].
bool coderCanAct(String status) =>
    !_coderCannotAct.contains(status.trim().toUpperCase());

/// The row's colour for the server's queue_urgency; null when not late.
Color? queueUrgencyColor(String? urgency) => switch (urgency) {
      'red' => const Color(0xFFD32F2F),
      'yellow' => const Color(0xFFF2B705),
      _ => null,
    };

String f2fLabel(String? status) => switch (status) {
      'received' => 'Received',
      'missing' => 'Missing',
      'not_required' => 'Not required',
      _ => '-',
    };
