import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';

// ── Episode Chart Dropdown ────────────────────────────────────────────────────
class EpisodeChartDropdownData {
  final int ptEpisodeId;
  final int episodeId;
  final int chartId;
  final String label;
  final String episodeFrom;
  final String episodeTo;
  /// The episode in effect today.
  final bool isCurrent;
  /// "Ch #1 Ep #1:04/29/2025-06/27/2025".
  final String displayLabel;

  EpisodeChartDropdownData({
    required this.ptEpisodeId,
    required this.episodeId,
    required this.chartId,
    required this.label,
    required this.episodeFrom,
    required this.episodeTo,
    this.isCurrent = false,
    this.displayLabel = '',
  });

  /// What every episode picker shows. After a recert one chart has several
  /// episodes, so the episode number must always be there ([label] lacks it).
  String get pickerLabel {
    if (displayLabel.isNotEmpty) return displayLabel;
    final from = ClinicTime.parse(episodeFrom);
    final to = ClinicTime.parse(episodeTo);
    final name = 'Ch #$chartId Ep #$episodeId';
    return from == null || to == null
        ? name
        : '$name:${usDate(from)}-${usDate(to)}';
  }
}

/// The episode to open on: the one the server marks as current, else the one
/// that started last. The next episode is created when the recert visit is
/// done, up to 5 days before it starts, so the last one in the list may still
/// be in the future.
EpisodeChartDropdownData? episodeInEffect(
    List<EpisodeChartDropdownData> episodes,
    {DateTime? today}) {
  if (episodes.isEmpty) return null;
  for (final e in episodes) {
    if (e.isCurrent) return e;
  }
  final now = today ?? ClinicTime.today();
  EpisodeChartDropdownData? started;
  DateTime? startedOn;
  for (final e in episodes) {
    final from = ClinicTime.parse(e.episodeFrom);
    if (from == null || from.isAfter(now)) continue;
    if (startedOn == null || !from.isBefore(startedOn)) {
      started = e;
      startedOn = from;
    }
  }
  return started ?? episodes.last;
}

// ── LUPA ──────────────────────────────────────────────────────────────────────
class LupaData {
  final LupaEpisodeData episode;
  final LupaPeriodData first30;
  final LupaPeriodData second30;

  LupaData({
    required this.episode,
    required this.first30,
    required this.second30,
  });

  /// GET /patient-visits/lupa/{ptId}/{episodeId}. Null without an episode.
  /// Thresholds are dropped when the backend says Medicare is not primary.
  static LupaData? fromJson(Object? json) {
    if (json is! Map || json['episode'] is! Map) return null;
    final ep = json['episode'] as Map;
    final medicare = json['isMedicare'] != false;
    return LupaData(
      episode: LupaEpisodeData(
        ptEpisodeId: _lupaInt(ep['pt_episodeId']) ?? 0,
        episodeFrom: '${ep['episodeFrom'] ?? ''}',
        episodeTo: '${ep['episodeTo'] ?? ''}',
      ),
      first30: LupaPeriodData.fromJson(json['first30'], medicare: medicare),
      second30: LupaPeriodData.fromJson(json['second30'], medicare: medicare),
    );
  }
}

int? _lupaInt(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');

class LupaEpisodeData {
  final int ptEpisodeId;
  final String episodeFrom;
  final String episodeTo;

  LupaEpisodeData({
    required this.ptEpisodeId,
    required this.episodeFrom,
    required this.episodeTo,
  });
}

class LupaPeriodData {
  final String dateFrom;
  final String dateTo;
  final int completedVisits;
  final int totalVisits;

  /// The visits this period needs for full Medicare payment; null when the
  /// backend sends none (then no threshold and no warning are shown).
  final int? threshold;

  LupaPeriodData({
    required this.dateFrom,
    required this.dateTo,
    required this.completedVisits,
    required this.totalVisits,
    this.threshold,
  });

  factory LupaPeriodData.fromJson(Object? json, {bool medicare = true}) {
    final j = json is Map ? json : const {};
    final threshold = _lupaInt(j['threshold']);
    return LupaPeriodData(
      dateFrom: '${j['dateFrom'] ?? ''}',
      dateTo: '${j['dateTo'] ?? ''}',
      completedVisits: _lupaInt(j['completedVisits']) ?? 0,
      totalVisits: _lupaInt(j['totalVisits']) ?? 0,
      threshold: medicare && threshold != null && threshold > 0 ? threshold : null,
    );
  }
}

// ── Patient Daily Visit ───────────────────────────────────────────────────────
class PatientDailyVisitData {
  final int visitId;
  final String timeFrom;
  final String timeTo;
  final String status;
  final String visitTypeName;
  final DailyVisitDisciplineData discipline;
  final DailyVisitClinicianData clinician;

  PatientDailyVisitData({
    required this.visitId,
    required this.timeFrom,
    required this.timeTo,
    required this.status,
    required this.visitTypeName,
    required this.discipline,
    required this.clinician,
  });
}

class DailyVisitDisciplineData {
  final int employeeTypeId;
  final String name;
  final String abbreviation;
  final String color;

  DailyVisitDisciplineData({
    required this.employeeTypeId,
    required this.name,
    required this.abbreviation,
    required this.color,
  });
}

class DailyVisitClinicianData {
  final int employeeId;
  final String name;
  final String? imgUrl;

  DailyVisitClinicianData({
    required this.employeeId,
    required this.name,
    this.imgUrl,
  });
}

// ── Patient Schedule ──────────────────────────────────────────────────────────
class PatientScheduleData {
  final PatientScheduleEpisodeData episode;
  final List<PatientScheduleVisitData> visits;

  PatientScheduleData({
    required this.episode,
    required this.visits,
  });
}

class PatientScheduleEpisodeData {
  final int ptEpisodeId;
  final int ptId;
  final int chartId;
  final int episodeId;
  final String episodeFrom;
  final String episodeTo;
  final String mid30DayDate;

  PatientScheduleEpisodeData({
    required this.ptEpisodeId,
    required this.ptId,
    required this.chartId,
    required this.episodeId,
    required this.episodeFrom,
    required this.episodeTo,
    required this.mid30DayDate,
  });
}

class PatientScheduleVisitData {
  final int visitId;
  final String visitDate;
  final String timeFrom;
  final String timeTo;
  final String status;
  final String visitTypeName;
  final PatientScheduleDisciplineData discipline;
  final PatientScheduleClinicianData clinician;
  final bool isEpisodeStart;
  final bool is2nd30DayStart;

  PatientScheduleVisitData({
    required this.visitId,
    required this.visitDate,
    required this.timeFrom,
    required this.timeTo,
    required this.status,
    required this.visitTypeName,
    required this.discipline,
    required this.clinician,
    required this.isEpisodeStart,
    required this.is2nd30DayStart,
  });
}

class PatientScheduleDisciplineData {
  final int employeeTypeId;
  final String name;
  final String abbreviation;
  final String color;

  PatientScheduleDisciplineData({
    required this.employeeTypeId,
    required this.name,
    required this.abbreviation,
    required this.color,
  });
}

class PatientScheduleClinicianData {
  final int employeeId;
  final String name;
  final String? imgUrl;

  PatientScheduleClinicianData({
    required this.employeeId,
    required this.name,
    this.imgUrl,
  });
}