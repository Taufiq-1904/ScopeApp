import 'package:flutter/foundation.dart';

class RefreshSettings {
  RefreshSettings._();

  static final RefreshSettings instance = RefreshSettings._();

  final ValueNotifier<int> refreshIntervalSeconds = ValueNotifier<int>(10);

  void setIntervalSeconds(int seconds) {
    refreshIntervalSeconds.value = seconds;
  }
}
