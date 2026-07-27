import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kAsrEngineKey = 'asr_engine';

/// Speech-to-text backend used by [VoiceInputButton]. Lets the user A/B the
/// two proxied engines (Aliyun Bailian vs Volcengine) from the settings page.
enum AsrEngine {
  aliyun,
  volcengine;

  /// Value sent as the `?engine=` query param on `/asr/stream`.
  String get wireValue => name;
}

class AsrEngineNotifier extends Notifier<AsrEngine> {
  late final SharedPreferences _prefs;

  @override
  AsrEngine build() {
    _prefs = ref.read(_asrEnginePrefsProvider);
    final saved = _prefs.getString(_kAsrEngineKey);
    return _fromString(saved);
  }

  Future<void> setEngine(AsrEngine engine) async {
    state = engine;
    await _prefs.setString(_kAsrEngineKey, engine.name);
  }

  AsrEngine _fromString(String? value) {
    switch (value) {
      case 'volcengine':
        return AsrEngine.volcengine;
      default:
        return AsrEngine.aliyun;
    }
  }
}

final _asrEnginePrefsProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Override _asrEnginePrefsProvider with SharedPreferences');
});

final asrEngineProvider = NotifierProvider<AsrEngineNotifier, AsrEngine>(
  AsrEngineNotifier.new,
);

/// Call this in ProviderScope.overrides to inject SharedPreferences.
asrEnginePrefsOverride(SharedPreferences prefs) =>
    _asrEnginePrefsProvider.overrideWithValue(prefs);
