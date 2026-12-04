class CareAnalysisRepository {
  static const String _base = '/care-analysis';

  // GET /care-analysis/patient/:patientId?episodeId=&chartId=
  static String patient({required int ptId, int? episodeId, int? chartId}) {
    final query = <String>[
      if (episodeId != null) 'episodeId=$episodeId',
      if (chartId != null) 'chartId=$chartId',
    ];
    final qs = query.isEmpty ? '' : '?${query.join('&')}';
    return '$_base/patient/$ptId$qs';
  }
}
