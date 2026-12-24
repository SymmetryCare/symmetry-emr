// Loads the Clinician Type Master (GET /employee-types/clinician-master) into
// ClinicianMaster.current, once per session. Until it arrives, or when it
// fails, the rules use the guide's defaults.

import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api.dart';

import 'clinician_master.dart';

const kClinicianMasterPath = '/employee-types/clinician-master';

Future<void>? _loading;
bool _loaded = false;

/// Loads the master unless it is loaded or loading; a failed load is tried
/// again on the next call.
Future<void> loadClinicianMaster(BuildContext context) {
  if (_loaded) return Future.value();
  return _loading ??= () async {
    try {
      final response = await Api(context).get(path: kClinicianMasterPath);
      final data = response.data;
      if (response.statusCode == 200 && data is List) {
        ClinicianMaster.current = ClinicianMaster([
          for (final row in data)
            if (row is Map) ClinicianTypeRules.fromJson(Map<String, dynamic>.from(row)),
        ]);
        _loaded = true;
      }
    } catch (e) {
      debugPrint('Clinician Type Master not loaded, using the defaults: $e');
    } finally {
      _loading = null;
    }
  }();
}
