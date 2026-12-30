import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/router/emr_routes.dart';

/// The Clinical Manager desktop's URLs, and which role opens on it.
void main() {
  tearDown(() => EmrRoutes.bootRole = '');

  test('the module root opens each role\'s own desktop', () {
    const Map<String, String> homes = <String, String>{
      'Clinical Manager': '/clinical-manager/dashboard',
      'QA': '/qa/dashboard',
      'Coder': '/coder/dashboard',
      'Clinical': '/dashboard',
      'QA Manager': '/dashboard',
      '': '/dashboard',
    };
    homes.forEach((String role, String home) {
      EmrRoutes.bootRole = role;
      expect(EmrRoutes.canonical(Uri.parse('/')), home, reason: role);
    });
  });

  test('every Clinical Manager page has a URL that opens it again', () {
    const List<String> slugs = <String>[
      'dashboard',
      'my-tasks',
      'case-conference',
      'clinician-calendar',
      'my-clinicians',
      'reports',
      'clinician-settings',
    ];
    for (int slot = 0; slot < slugs.length; slot++) {
      final EmrPage page = EmrPage.of(EmrDesktop.clinicalManager, slot);
      expect(page.path, '/clinical-manager/${slugs[slot]}');
      expect(EmrRoutes.parse(Uri.parse(page.path)), EmrLocation(page));
      expect(EmrRoutes.canonical(Uri.parse(page.path)), isNull);
    }
  });

  test('old and unknown Clinical Manager URLs open its dashboard', () {
    for (final String url in <String>[
      '/clinicalDesktop',
      '/clinical-manager',
      '/clinical-manager/nothing',
    ]) {
      expect(EmrRoutes.canonical(Uri.parse(url)), '/clinical-manager/dashboard');
    }
  });

  test('the other desktops keep their URLs', () {
    for (final String url in <String>[
      '/patients',
      '/patients/patient/protocol',
      '/qa/my-tasks',
      '/coder/chat',
    ]) {
      expect(EmrRoutes.canonical(Uri.parse(url)), isNull, reason: url);
    }
  });

  test('signing in opens the Clinical Manager desktop for that role only', () {
    EmrRoutes.signedInAs('Clinical Manager');
    expect(EmrRoutes.loginHome, '/clinical-manager/dashboard');
    expect(EmrRoutes.home, '/clinical-manager/dashboard');

    // A clinician signing in after them, without a page reload.
    EmrRoutes.signedInAs('Clinical');
    expect(EmrRoutes.loginHome, '/dashboard');
    expect(EmrRoutes.home, '/dashboard');

    // QA and Coder still land where the login always led.
    EmrRoutes.bootRole = '';
    EmrRoutes.signedInAs('QA');
    expect(EmrRoutes.loginHome, '/dashboard');
  });
}
