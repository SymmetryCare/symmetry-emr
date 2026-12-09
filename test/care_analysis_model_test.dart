import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/care_analysis_model.dart';

void main() {
  test('parses the estimated blocks and every rule-based value', () {
    final d = CareAnalysisData.fromJson({
      'status': 'preliminary',
      'pdgm': {
        'periods': [
          {
            'periodNumber': 1,
            'hhrg': '1HB21',
            'lupaThreshold': 4,
            'admissionSource': 'community',
            'timing': 'early',
            'clinicalGroup': {'code': 'H', 'label': 'MMTA - Endocrine'},
            'functionalImpairment': 'medium',
            'comorbidityAdjustment': 'low',
          }
        ]
      },
      'vbp': {
        'dischargeFunctionScore': {'actual': 71.5, 'expected': 68.2, 'isProjected': true}
      },
      'frequencyGuidance': [
        {
          'periodNumber': 1,
          'lengthOfStay': '1-30 days',
          'disciplines': [
            {'discipline': 'SN', 'predictedVisits': '5-7', 'likelihood': 'high'},
            {'discipline': 'ST', 'predictedVisits': null, 'likelihood': 'none'},
          ]
        }
      ],
      'notComputed': [],
      'estimated': ['pdgm', 'vbp', 'frequencyGuidance'],
    });
    expect(d.isEstimated('pdgm'), isTrue);
    expect(d.isEstimated('other.timelyInitiationOfCare'), isFalse);
    final p = d.pdgmPeriods!.single;
    expect(p.hhrg, '1HB21');
    expect(p.lupaThreshold, 4);
    expect(p.clinicalGroupLabel, 'MMTA - Endocrine');
    expect(d.dfsActual, 71.5);
    expect(d.dfsExpected, 68.2);
    expect(d.frequencyGuidance!.single.disciplines.last.likelihood, 'none');
  });

  test('an older response without "estimated" has none', () {
    expect(CareAnalysisData.fromJson({'status': 'complete'}).estimated, isEmpty);
  });
}
