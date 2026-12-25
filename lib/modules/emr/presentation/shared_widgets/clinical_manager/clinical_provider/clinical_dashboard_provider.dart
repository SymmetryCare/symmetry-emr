import 'package:flutter/material.dart';
class ClinicalDashboardProvider extends ChangeNotifier {
  final PageController tabPageController = PageController(initialPage: 0);

  int _selectedIndex = 0;
  int get selectedIndex => _selectedIndex;

  void selectButton(int index) {
    _selectedIndex = index;
    notifyListeners();
  }

  void selectButtonWhenReady(int index) {
    _selectedIndex = index;
    notifyListeners();
    _jumpWhenAttached(index);
  }

  void _jumpWhenAttached(int index, [int retryCount = 0]) {
    if (tabPageController.hasClients) {
      tabPageController.jumpToPage(index);
    } else if (retryCount < 10) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _jumpWhenAttached(index, retryCount + 1);
      });
    }
  }

  @override
  void dispose() {
    tabPageController.dispose();
    super.dispose();
  }
}