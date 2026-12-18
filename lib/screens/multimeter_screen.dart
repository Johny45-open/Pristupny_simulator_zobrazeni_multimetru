import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';
import '../services/beep_service.dart';
import '../services/continuity_service.dart';
import '../services/formatting_service.dart';
import '../services/realistic_display_service.dart';
import '../widgets/seven_segment_display.dart';
import '../widgets/bargraph.dart';
import '../l10n/app_localizations.dart';
import '../l10n/spoken_units.dart';

class MultimeterScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  const MultimeterScreen({super.key, required this.themeMode, required this.onThemeModeChanged});

  @override
  State<MultimeterScreen> createState() => _MultimeterScreenState();
}

class _MultimeterScreenState extends State<MultimeterScreen> with WidgetsBindingObserver {
  final FlutterTts _tts = FlutterTts();
  final FocusScopeNode _scopeNode = FocusScopeNode();
  final FocusNode _inputFocus = FocusNode();
  final TextEditingController _inputCtrl = TextEditingController(text: '0');
  final ScrollController _scrollCtrl = ScrollController();
  final BeepService _beep = BeepService();

  static const MethodChannel _accChannel = MethodChannel('com.example.mluvici_kalkulacka/accessibility');
  static const MethodChannel _accChannel2 = MethodChannel('com.example.pristupny_simulator_zobrazeni_multimetru/accessibility');

  MultimeterDisplayType _displayType = MultimeterDisplayType.c1999;
  MeasurementQuantity _quantity = MeasurementQuantity.voltage;
  bool _autoRange = true;
  RangeOption? _manualRange;
  double _rawValue = 0;
  String _inputText = '0';
  double _speechRate = 0.5;
  double _speechVolume = 1.0;
  bool _ttsEnabled = true;
  bool _beepEnabled = true;
  BeepMode _beepMode = BeepMode.periodic;
  double _beepPeriodSec = 2.0;
  bool _engineeringScaling = true;
  ScreenReaderMode _screenReaderMode = ScreenReaderMode.auto;
  bool _accessibleNavigation = false;
  String? _lastTtsLocale;
  Timer? _debounceSpeak;
  bool _prevOverload = false;
  bool _prevContinuity = false;
  Timer? _autoSonifyDebounce;
  double _lastSonifiedFraction = -1;

  // Realistické zobrazení
  RealisticConfig _realistic = const RealisticConfig();
  final RealisticDisplayController _realisticCtrl = RealisticDisplayController();
  double _displayedRaw = 0;
  DateTime _lastChangeTime = DateTime.now();
  Timer? _readingTimer;
  Timer? _blinkTimer;
  bool _blinkOn = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshAccessibility();
    _initTts();
    _loadPrefs();
    _restartReadingTimer();
    _blinkTimer = Timer.periodic(const Duration(milliseconds: 350), (_) {
      if (!mounted) return;
      if (_formatted.isOverload && _realistic.bargraphEnabled) {
        setState(() => _blinkOn = !_blinkOn);
      } else if (!_blinkOn) {
        setState(() => _blinkOn = true);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scopeNode.requestFocus();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Synchronizovat s MediaQuery.accessibleNavigation (spolehlivější než jen platformDispatcher)
    final mq = MediaQuery.maybeOf(context);
    if (mq != null) {
      final mqNav = mq.accessibleNavigation;
      if (mqNav != _accessibleNavigation) {
        // jen aktualizovat stav, pokud je režim auto
        if (_screenReaderMode == ScreenReaderMode.auto) {
          setState(() => _accessibleNavigation = mqNav);
        } else if (mqNav) {
          // i při manuálním režimu držet informaci pro případ přepnutí na auto
          _accessibleNavigation = mqNav;
        }
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scopeNode.dispose();
    _inputFocus.dispose();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    _debounceSpeak?.cancel();
    _autoSonifyDebounce?.cancel();
    _readingTimer?.cancel();
    _blinkTimer?.cancel();
    _beep.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _initTts() async {
    await _tts.setQueueMode(0);
    await _tts.setSpeechRate(_speechRate);
    await _tts.setVolume(_speechVolume);
  }

  Future<void> _loadPrefs() async {
    try {
      final p = await SharedPreferences.getInstance();
      setState(() {
        _displayType = MultimeterDisplayType.values[p.getInt('displayType') ?? 0];
        _quantity = MeasurementQuantity.values[p.getInt('quantity') ?? 0];
        _autoRange = p.getBool('autoRange') ?? true;
        final manualLabel = p.getString('manualRangeLabel');
        if (manualLabel != null) {
          final ranges = QuantityRanges.forQuantity(_quantity);
          _manualRange = ranges.where((r) => r.label == manualLabel).firstOrNull ?? ranges.first;
        } else {
          _manualRange = QuantityRanges.forQuantity(_quantity).firstWhere((r) => r.factor == 1.0, orElse: () => QuantityRanges.forQuantity(_quantity).first);
        }
        _ttsEnabled = p.getBool('ttsEnabled') ?? true;
        _beepEnabled = p.getBool('beepEnabled') ?? true;
        _beepMode = BeepMode.values[p.getInt('beepMode') ?? 1];
        _beepPeriodSec = p.getDouble('beepPeriodSec') ?? 2.0;
        _engineeringScaling = p.getBool('engineeringScaling') ?? true;
        _screenReaderMode = ScreenReaderMode.values[p.getInt('screenReaderMode') ?? 0];
        // realistic
        final segsIdx = p.getInt('bargraphSegments') ?? 1;
        final segs = BargraphSegments.values[segsIdx.clamp(0, BargraphSegments.values.length - 1)];
        _realistic = RealisticConfig(
          enabled: p.getBool('realisticEnabled') ?? true,
          readingRateHz: p.getDouble('readingRateHz') ?? 3.0,
          settlingMs: p.getInt('settlingMs') ?? 800,
          jitterEnabled: p.getBool('jitterEnabled') ?? true,
          jitterSpanCounts: p.getInt('jitterSpanCounts') ?? 2,
          huntingEnabled: p.getBool('huntingEnabled') ?? true,
          bargraphEnabled: p.getBool('bargraphEnabled') ?? true,
          bargraphSegments: segs,
          bargraphSonification: p.getBool('bargraphSonification') ?? true,
          bargraphAutoSonification: p.getBool('bargraphAutoSonification') ?? true,
        );
        _displayedRaw = _rawValue;
        _lastChangeTime = DateTime.now().subtract(Duration(milliseconds: _realistic.settlingMs + 100));
      });
      _beep.configure(enabled: _beepEnabled, mode: _beepMode, period: Duration(milliseconds: (_beepPeriodSec * 1000).round()));
      _restartReadingTimer();
    } catch (_) {}
  }

  Future<void> _savePrefs() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt('displayType', _displayType.index);
      await p.setInt('quantity', _quantity.index);
      await p.setBool('autoRange', _autoRange);
      if (_manualRange != null) await p.setString('manualRangeLabel', _manualRange!.label);
      await p.setBool('ttsEnabled', _ttsEnabled);
      await p.setBool('beepEnabled', _beepEnabled);
      await p.setInt('beepMode', _beepMode.index);
      await p.setDouble('beepPeriodSec', _beepPeriodSec);
      await p.setBool('engineeringScaling', _engineeringScaling);
      await p.setInt('screenReaderMode', _screenReaderMode.index);
      await p.setBool('realisticEnabled', _realistic.enabled);
      await p.setDouble('readingRateHz', _realistic.readingRateHz);
      await p.setInt('settlingMs', _realistic.settlingMs);
      await p.setBool('jitterEnabled', _realistic.jitterEnabled);
      await p.setInt('jitterSpanCounts', _realistic.jitterSpanCounts);
      await p.setBool('huntingEnabled', _realistic.huntingEnabled);
      await p.setBool('bargraphEnabled', _realistic.bargraphEnabled);
      await p.setInt('bargraphSegments', _realistic.bargraphSegments.index);
      await p.setBool('bargraphSonification', _realistic.bargraphSonification);
      await p.setBool('bargraphAutoSonification', _realistic.bargraphAutoSonification);
    } catch (_) {}
  }

  void _restartReadingTimer() {
    _readingTimer?.cancel();
    final periodMs = (1000 / _realistic.readingRateHz).round().clamp(100, 1000);
    _readingTimer = Timer.periodic(Duration(milliseconds: periodMs), (_) => _onReadingTick());
  }

  void _onReadingTick() {
    _handleContinuityBeep();
    if (!_realistic.enabled) {
      if (_displayedRaw != _rawValue) {
        setState(() => _displayedRaw = _rawValue);
        _handleOverloadBeep();
        _scheduleAutoSonify();
      }
      return;
    }
    final elapsed = DateTime.now().difference(_lastChangeTime).inMilliseconds;
    final next = _realisticCtrl.computeDisplayedRaw(
      targetRaw: _rawValue,
      elapsedSinceChangeMs: elapsed,
      config: _realistic,
      displayType: _displayType,
      quantity: _quantity,
      autoRange: _autoRange,
      manualRange: _manualRange,
      engineeringScaling: _engineeringScaling,
    );
    if ((next - _displayedRaw).abs() > 1e-12 || elapsed < _realistic.settlingMs) {
      setState(() => _displayedRaw = next);
      _handleOverloadBeep();
      _scheduleAutoSonify();
    } else if (_displayedRaw != _rawValue) {
      setState(() => _displayedRaw = _rawValue);
      _handleOverloadBeep();
      _scheduleAutoSonify();
    }
  }

  void _markChanged() {
    _lastChangeTime = DateTime.now();
    // okamžitý první tik pro rychlou odezvu
    _onReadingTick();
    _scheduleAutoSonify();
  }

  void _announceBargraph() {
    final l10n = AppLocalizations.of(context)!;
    final f = _formatted;
    final fraction = RealisticDisplayController.bargraphFraction(f, _displayType);
    final active = RealisticDisplayController.activeSegments(fraction, _realistic.bargraphSegments.count);
    final pct = (fraction * 100).round();
    final unit = l10n.spokenUnit(_quantity, f.unitText);
    final text = f.isOverload
        ? 'Bargraf přetečení, $active z ${_realistic.bargraphSegments.count}'
        : 'Bargraf $active z ${_realistic.bargraphSegments.count} dílků, $pct procent, ${f.segmentText} $unit';
    speak(text, force: true);
    if (_realistic.bargraphSonification) _beep.playBargraphTone(fraction);
  }

  void _triggerAutoSonify() {
    if (!_realistic.bargraphEnabled || !_realistic.bargraphAutoSonification) return;
    final f = _formatted;
    // při OL nehraje auto-tón, OL má vlastní pípání
    if (f.isOverload) return;
    final fraction = RealisticDisplayController.bargraphFraction(f, _displayType);
    // hystereze – nehrát při jitteru <2%
    if ((_lastSonifiedFraction - fraction).abs() < 0.02 && _lastSonifiedFraction >= 0) return;
    _lastSonifiedFraction = fraction;
    _beep.playBargraphTone(fraction);
  }

  void _scheduleAutoSonify() {
    if (!_realistic.bargraphEnabled || !_realistic.bargraphAutoSonification) return;
    _autoSonifyDebounce?.cancel();
    _autoSonifyDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      _triggerAutoSonify();
    });
  }

  void _updateRealistic(RealisticConfig c) {
    final wasAuto = _realistic.bargraphAutoSonification;
    final wasEnabled = _realistic.bargraphEnabled;
    setState(() => _realistic = c);
    if (!c.bargraphAutoSonification || !c.bargraphEnabled) {
      _autoSonifyDebounce?.cancel();
      if (!c.bargraphEnabled || (wasAuto && !c.bargraphAutoSonification)) {
        _lastSonifiedFraction = -1;
      }
    } else if (!wasAuto && c.bargraphAutoSonification && wasEnabled) {
      _lastSonifiedFraction = -1;
      _scheduleAutoSonify();
    }
    _savePrefs();
    _restartReadingTimer();
    _markChanged();
    _beep.playChange();
  }

  bool get _isContinuity =>
      _quantity == MeasurementQuantity.continuity && ContinuityService.isContinuity(_rawValue);

  void _handleContinuityBeep() {
    final now = _isContinuity;
    if (now) {
      if (!_prevContinuity) {
        _beep.playContinuity();
        _startContinuityPeriodic();
      } else if (_beepMode == BeepMode.periodic &&
          _beep.period.inMilliseconds != (_beepPeriodSec * 1000).round()) {
        _startContinuityPeriodic();
      }
    } else if (_prevContinuity) {
      _beep.stopPeriodic();
    }
    _prevContinuity = now;
  }

  void _startContinuityPeriodic() {
    if (_beepMode != BeepMode.periodic) return;
    _beep.startPeriodic(
      isStillActive: () => _isContinuity,
      play: _beep.playContinuity,
    );
  }

  void _syncBeeps() {
    final continuity = _isContinuity;
    final overload = !continuity && _formatted.isOverload;
    _prevContinuity = false;
    _prevOverload = false;
    if (!continuity && !overload) {
      _beep.stopPeriodic();
    }
    _handleContinuityBeep();
    _handleOverloadBeep();
  }

  void _handleOverloadBeep() {
    final f = _formatted;
    final now = f.isOverload;
    final continuity = _quantity == MeasurementQuantity.continuity;
    if (now && !_prevOverload && !continuity) {
      _beep.playOverloadSingle();
      if (_beepMode == BeepMode.periodic) {
        _beep.startPeriodic(
          isStillActive: () => _formatted.isOverload,
          play: _beep.playOverloadSingle,
        );
      }
    } else if (!now && _prevOverload) {
      _beep.stopPeriodic();
    }
    if (now && continuity) {
      _beep.stopPeriodic();
    }
    if (now && !continuity && _beepMode == BeepMode.periodic &&
        _beep.period.inMilliseconds != (_beepPeriodSec * 1000).round()) {
      _beep.configure(enabled: _beepEnabled, mode: _beepMode, period: Duration(milliseconds: (_beepPeriodSec * 1000).round()));
      _beep.startPeriodic(
        isStillActive: () => _formatted.isOverload,
        play: _beep.playOverloadSingle,
      );
    }
    _prevOverload = now && !continuity;
  }

  bool get _isScreenReaderActive {
    switch (_screenReaderMode) {
      case ScreenReaderMode.on:
        return true;
      case ScreenReaderMode.off:
        return false;
      case ScreenReaderMode.auto:
        return _accessibleNavigation;
    }
  }

  Future<void> _refreshAccessibility() async {
    bool? result;
    try {
      result = await _accChannel.invokeMethod<bool>('isTalkBackEnabled');
    } catch (_) {}
    if (result == null) {
      try {
        result = await _accChannel2.invokeMethod<bool>('isTalkBackEnabled');
      } catch (_) {}
    }
    if (result != null && mounted) {
      setState(() => _accessibleNavigation = result!);
      return;
    }
    if (mounted) {
      final mqNav = MediaQuery.maybeOf(context)?.accessibleNavigation;
      final pdNav = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.accessibleNavigation;
      setState(() => _accessibleNavigation = mqNav ?? pdNav);
    }
  }

  @override
  void didChangeAccessibilityFeatures() => _refreshAccessibility();
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _refreshAccessibility();
  }

  void _updateTtsLocale() {
    if (!mounted) return;
    final code = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final lang = code == 'en' ? 'en-US' : 'cs-CZ';
    if (_lastTtsLocale == lang) return;
    _lastTtsLocale = lang;
    _tts.setLanguage(lang);
  }

  Future<void> speak(String text, {bool force = false}) async {
    _updateTtsLocale();
    if (text.isEmpty || !_ttsEnabled || !mounted || (_isScreenReaderActive && !force)) return;
    try {
      if (force) await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  FormattedResult get _formatted {
    final raw = _realistic.enabled ? _displayedRaw : _rawValue;
    return FormattingService.format(
      rawValue: raw,
      displayType: _displayType,
      quantity: _quantity,
      autoRange: _autoRange,
      manualRange: _manualRange,
      engineeringScaling: _engineeringScaling,
    );
  }

  void _parseInput(String s) {
    // povolit čárku jako desetinnou
    final norm = s.replaceAll(',', '.').trim();
    if (norm.isEmpty || norm == '-' || norm == '.' || norm == '-.') {
      if (_rawValue != 0) {
        _rawValue = 0;
        _markChanged();
      }
      return;
    }
    final v = double.tryParse(norm);
    if (v != null && v != _rawValue) {
      _rawValue = v;
      _markChanged();
    } else if (v != null) {
      _rawValue = v;
    }
  }

  void _onInputChanged(String s) {
    setState(() {
      _inputText = s;
      _parseInput(s);
    });
    _handleOverloadBeep();
    _handleContinuityBeep();
    _scheduleAutoSonify();
    _debounceSpeak?.cancel();
    _debounceSpeak = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final f = _formatted;
      if (f.isOverload) {
        final unit = AppLocalizations.of(context)!.spokenUnit(_quantity, f.unitText);
        speak(f.isNegativeOverload ? 'Mínus OL, přetečení, $unit' : 'OL, přetečení, $unit', force: true);
      }
    });
  }

  void _setQuantity(MeasurementQuantity q) {
    final changed = q != _quantity;
    setState(() {
      _quantity = q;
      final ranges = QuantityRanges.forQuantity(q);
      if (_manualRange == null || !ranges.contains(_manualRange)) {
        _manualRange = ranges.firstWhere((r) => r.factor == 1.0, orElse: () => ranges.first);
      } else {
        // keep if still valid
      }
    });
    _markChanged();
    _savePrefs();
    if (changed) _beep.playChange();
    _handleOverloadBeep();
    final l10n = AppLocalizations.of(context)!;
    String name;
    switch (q) {
      case MeasurementQuantity.voltage:
        name = l10n.quantityVoltage;
        break;
      case MeasurementQuantity.current:
        name = l10n.quantityCurrent;
        break;
      case MeasurementQuantity.resistance:
        name = l10n.quantityResistance;
        break;
      case MeasurementQuantity.capacitance:
        name = l10n.quantityCapacitance;
        break;
      case MeasurementQuantity.frequency:
        name = l10n.quantityFrequency;
        break;
      case MeasurementQuantity.temperature:
        name = l10n.quantityTemperature;
        break;
      case MeasurementQuantity.diode:
        name = l10n.quantityDiode;
        break;
      case MeasurementQuantity.continuity:
        name = l10n.quantityContinuity;
        break;
    }
    speak(l10n.quantityChanged(name), force: true);
    _scopeNode.requestFocus();
  }

  void _setDisplayType(MultimeterDisplayType t) {
    setState(() => _displayType = t);
    _markChanged();
    _savePrefs();
    _beep.playChange();
    _handleOverloadBeep();
    _scheduleAutoSonify();
    final l10n = AppLocalizations.of(context)!;
    speak(l10n.displayTypeChanged(t.labelCs), force: true);
    _scopeNode.requestFocus();
  }

  void _toggleAuto() {
    setState(() => _autoRange = !_autoRange);
    _markChanged();
    _savePrefs();
    _beep.playChange();
    _handleOverloadBeep();
    _scheduleAutoSonify();
    final l10n = AppLocalizations.of(context)!;
    if (_autoRange) {
      speak(l10n.autoEnabled, force: true);
    } else {
      final r = _manualRange == null ? '' : l10n.spokenUnit(_quantity, _manualRange!.label);
      speak(l10n.autoDisabled(r), force: true);
    }
  }

  void _cycleRange(int dir) {
    final ranges = QuantityRanges.forQuantity(_quantity);
    if (ranges.length <= 1) return;
    int idx = _manualRange == null ? 0 : ranges.indexOf(_manualRange!);
    if (idx < 0) idx = 0;
    idx = (idx + dir) % ranges.length;
    if (idx < 0) idx += ranges.length;
    setState(() {
      _manualRange = ranges[idx];
      if (_autoRange) _autoRange = false;
    });
    _markChanged();
    _savePrefs();
    _beep.playChange();
    _handleOverloadBeep();
    _scheduleAutoSonify();
    final l10n = AppLocalizations.of(context)!;
    speak(l10n.rangeChanged(l10n.spokenUnit(_quantity, ranges[idx].label)), force: true);
  }

  void _stepValue(double delta) {
    final f = _formatted;
    // krok = 1 na posledním místě displeje
    // spočti decimalPlaces z aktuálního scaled
    final scaled = f.scaledValue;
    final absInt = scaled.abs().truncate();
    final digits = _displayType.digitCount;
    final intPartDigits = absInt == 0 ? 1 : absInt.toString().length;
    int dec = (digits - intPartDigits).clamp(0, 4);
    double step = dec == 0 ? 1 : 1 / _pow10(dec);
    // převod na rawValue step
    final factor = f.usedRange?.factor ?? 1.0;
    final rawStep = step * factor * delta;
    double next = _rawValue + rawStep;
    // clamp rozumně
    setState(() {
      _rawValue = next;
      _inputText = _formatInput(next);
      _inputCtrl.text = _inputText;
      _inputCtrl.selection = TextSelection.collapsed(offset: _inputCtrl.text.length);
    });
    _markChanged();
    _handleOverloadBeep();
    _scheduleAutoSonify();
    final nf = _formatted;
    if (nf.isOverload) {
      speak(nf.isNegativeOverload ? 'Mínus OL' : 'OL', force: true);
    }
  }

  double _pow10(int n) {
    double r = 1;
    for (int i = 0; i < n; i++) r *= 10;
    return r;
  }

  String _formatInput(double v) {
    // zachovat desetinnou tečku, ale bez zbytečných nul
    String s = v.toString();
    if (s.contains('e') || s.contains('E')) s = v.toStringAsFixed(6);
    if (s.contains('.')) {
      s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    }
    if (s == '-0') s = '0';
    return s;
  }

  void _clear() {
    setState(() {
      _inputText = '0';
      _inputCtrl.text = '0';
      _rawValue = 0;
      _displayedRaw = 0;
    });
    _markChanged();
    _handleOverloadBeep();
    _scheduleAutoSonify();
    speak(AppLocalizations.of(context)!.cleared, force: true);
  }

  // Nové: vrací KeyEventResult, funguje i když má fokus potomek (bublá přes FocusScope).
  // Neblokuje čtečku – všechny zkratky fungují i s TalkBackem; číslice prochází vždy.
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final isCtrl = HardwareKeyboard.instance.isControlPressed;
    final isShift = HardwareKeyboard.instance.isShiftPressed;
    final char = e.character;
    final textFieldFocused = _inputFocus.hasFocus;

    // Pokud má fokus TextField, necháme nativní zpracování číslic/tečky/mínus a Backspace
    // (jinak by vznikla duplicita 1->11). Ostatní zkratky ale chceme zachytit i odtud.
    if (textFieldFocused) {
      if (char != null && RegExp(r'^[0-9.,\-]$').hasMatch(char)) {
        // číselné vstupy – nechat TextField
        // ale jednopísmenné zkratky jako V/A/R by jinak vložily písmeno do pole – ty zachytíme níže
        if (RegExp(r'^[0-9.,\-]$').hasMatch(char == ',' ? '.' : char)) {
          // pokud je to číslice/tečka/mínus/čárka, nechat projít
          // kontrola níže pro písmena se provede až po tomto návratu jen pro číslice
          final isDigitLike = RegExp(r'^[0-9.\-]$').hasMatch(char == ',' ? '.' : char);
          if (isDigitLike) return KeyEventResult.ignored;
        }
      }
      if (e.logicalKey == LogicalKeyboardKey.backspace) return KeyEventResult.ignored;
      // Tab necháme projít pro traversál, kromě Ctrl+Tab
      if (e.logicalKey == LogicalKeyboardKey.tab && !isCtrl) return KeyEventResult.ignored;
    }

    if (e.logicalKey == LogicalKeyboardKey.escape || e.logicalKey == LogicalKeyboardKey.delete) {
      _clear();
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.backspace) {
      if (_inputText.isNotEmpty) {
        final next = _inputText.substring(0, _inputText.length - 1);
        setState(() {
          _inputText = next.isEmpty ? '0' : next;
          _inputCtrl.text = _inputText;
          _inputCtrl.selection = TextSelection.collapsed(offset: _inputCtrl.text.length);
          _parseInput(_inputText);
        });
        _handleOverloadBeep();
        speak(AppLocalizations.of(context)!.deleted);
      }
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowUp) {
      _stepValue(1);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowDown) {
      _stepValue(-1);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.pageUp) {
      _cycleRange(1);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.pageDown) {
      _cycleRange(-1);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.f1) {
      _showHelp();
      return KeyEventResult.handled;
    }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.comma) {
      _showSettings();
      return KeyEventResult.handled;
    }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.keyT) {
      final next = widget.themeMode == ThemeMode.light ? ThemeMode.dark : widget.themeMode == ThemeMode.dark ? ThemeMode.system : ThemeMode.light;
      widget.onThemeModeChanged(next);
      final l10n = AppLocalizations.of(context)!;
      String name = next == ThemeMode.light ? l10n.themeLight : next == ThemeMode.dark ? l10n.themeDark : l10n.themeSystem;
      speak(l10n.themeChanged(name), force: true);
      return KeyEventResult.handled;
    }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.digit1) { _setDisplayType(MultimeterDisplayType.c1999); return KeyEventResult.handled; }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.digit2) { _setDisplayType(MultimeterDisplayType.c3999); return KeyEventResult.handled; }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.digit3) { _setDisplayType(MultimeterDisplayType.c5999); return KeyEventResult.handled; }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.digit4) { _setDisplayType(MultimeterDisplayType.c9999); return KeyEventResult.handled; }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.digit5) { _setDisplayType(MultimeterDisplayType.c19999); return KeyEventResult.handled; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyM) { _toggleAuto(); return KeyEventResult.handled; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyV) { _setQuantity(MeasurementQuantity.voltage); return KeyEventResult.handled; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyA) { _setQuantity(MeasurementQuantity.current); return KeyEventResult.handled; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyR) { _setQuantity(MeasurementQuantity.resistance); return KeyEventResult.handled; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyC) { _setQuantity(MeasurementQuantity.capacitance); return KeyEventResult.handled; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyF) { _setQuantity(MeasurementQuantity.frequency); return KeyEventResult.handled; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyT) { _setQuantity(MeasurementQuantity.temperature); return KeyEventResult.handled; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyD) { _setQuantity(MeasurementQuantity.diode); return KeyEventResult.handled; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyK) { _setQuantity(MeasurementQuantity.continuity); return KeyEventResult.handled; }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.tab) {
      if (isShift) {
        final idx = MeasurementQuantity.values.indexOf(_quantity);
        final next = MeasurementQuantity.values[(idx - 1 + MeasurementQuantity.values.length) % MeasurementQuantity.values.length];
        _setQuantity(next);
      } else {
        final idx = MeasurementQuantity.values.indexOf(_quantity);
        final next = MeasurementQuantity.values[(idx + 1) % MeasurementQuantity.values.length];
        _setQuantity(next);
      }
      return KeyEventResult.handled;
    }

    if (char != null) {
      String c = char;
      if (c == ',') c = '.';
      if (RegExp(r'^[0-9.\-]$').hasMatch(c)) {
        // Nepřidávat duplicitně, když má fokus TextField – už vráceno výše
        if (textFieldFocused) return KeyEventResult.ignored;
        String next;
        if (_inputText == '0' && c != '.' && c != '-') next = c == '-' ? '-' : c;
        else next = _inputText + c;
        if (RegExp(r'.*\..*\.').hasMatch(next)) return KeyEventResult.handled;
        if (next.indexOf('-', 1) != -1) return KeyEventResult.handled;
        setState(() {
          _inputText = next;
          _inputCtrl.text = next;
          _inputCtrl.selection = TextSelection.collapsed(offset: next.length);
          _parseInput(next);
        });
        _handleOverloadBeep();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _showHelp() {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        // semanticLabel = název trasy pro čtečku: „Nápověda“ místo „Upozornění“
        semanticLabel: l10n.helpTitle,
        title: Semantics(header: true, child: Text(l10n.helpTitle)),
        content: SingleChildScrollView(child: Text(l10n.helpText)),
        actions: [TextButton(onPressed: () { Navigator.pop(c); _scopeNode.requestFocus(); }, child: Text(l10n.close))],
      ),
    ).then((_) {
      if (mounted) _scopeNode.requestFocus();
    });
    speak(l10n.helpTitle, force: true);
  }

  void _showSettings() {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (ctx) => _SettingsDialog(
        displayType: _displayType,
        quantity: _quantity,
        autoRange: _autoRange,
        manualRange: _manualRange,
        themeMode: widget.themeMode,
        ttsEnabled: _ttsEnabled,
        beepEnabled: _beepEnabled,
        beepMode: _beepMode,
        beepPeriodSec: _beepPeriodSec,
        engineeringScaling: _engineeringScaling,
        screenReaderMode: _screenReaderMode,
        realistic: _realistic,
        onDisplayType: (v) { setState(()=>_displayType=v); _markChanged(); _savePrefs(); Navigator.pop(ctx); _scopeNode.requestFocus(); speak(l10n.displayTypeChanged(v.labelCs), force:true); },
        onQuantity: (v){ _setQuantity(v); Navigator.pop(ctx); _scopeNode.requestFocus(); },
        onAuto: (v){ setState(()=>_autoRange=v); _markChanged(); _savePrefs(); _handleOverloadBeep(); Navigator.pop(ctx); _scopeNode.requestFocus(); },
        onRange: (v){ setState((){ _manualRange=v; _autoRange=false; }); _markChanged(); _savePrefs(); Navigator.pop(ctx); _scopeNode.requestFocus(); speak(l10n.rangeChanged(l10n.spokenUnit(_quantity, v.label)), force:true); },
        onTheme: (v){ widget.onThemeModeChanged(v); Navigator.pop(ctx); _scopeNode.requestFocus(); },
        onTts: (v){ setState(()=>_ttsEnabled=v); _savePrefs(); Navigator.pop(ctx); _scopeNode.requestFocus(); },
        onBeepEnabled: (v){ setState(()=>_beepEnabled=v); _beep.configure(enabled: v, mode: _beepMode, period: Duration(milliseconds: (_beepPeriodSec*1000).round())); _savePrefs(); _syncBeeps(); Navigator.pop(ctx); _scopeNode.requestFocus(); },
        onBeepMode: (v){ setState(()=>_beepMode=v); _beep.configure(enabled: _beepEnabled, mode: v, period: Duration(milliseconds: (_beepPeriodSec*1000).round())); _savePrefs(); _syncBeeps(); Navigator.pop(ctx); _scopeNode.requestFocus(); },
        onBeepPeriod: (v){ setState(()=>_beepPeriodSec=v); _beep.configure(enabled: _beepEnabled, mode: _beepMode, period: Duration(milliseconds: (v*1000).round())); _savePrefs(); _syncBeeps(); _beep.playChange(); speak('${v.toStringAsFixed(1)} s', force:true); },
        onBeepPeriodDelta: (delta){ double nv = (_beepPeriodSec + delta).clamp(1.0, 5.0); nv = (nv*2).round()/2; setState(()=>_beepPeriodSec=nv); _beep.configure(enabled: _beepEnabled, mode: _beepMode, period: Duration(milliseconds: (nv*1000).round())); _savePrefs(); _syncBeeps(); _beep.playChange(); },
        onEngineeringScaling: (v){ setState(()=>_engineeringScaling=v); _markChanged(); _savePrefs(); _handleOverloadBeep(); Navigator.pop(ctx); _scopeNode.requestFocus(); },
        onScreenReader: (v){ setState(()=>_screenReaderMode=v); _savePrefs(); Navigator.pop(ctx); _scopeNode.requestFocus(); },
        onRealisticChanged: (c){ _updateRealistic(c); },
        onReadingRateDelta: (delta){ double nv = (_realistic.readingRateHz + delta).clamp(1.0, 10.0); nv = (nv*2).round()/2; _updateRealistic(_realistic.copyWith(readingRateHz: nv)); speak('${nv.toStringAsFixed(1)} čtení za sekundu', force:true); },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final f = _formatted;
    // Co čtečka ohlásí: hodnota + vyslovená jednotka („milivolt“, ne „mV“)
    final displaySemantics = f.isOverload
        ? '${f.isNegativeOverload ? l10n.minusOverloadShort : l10n.overloadShort}, ${l10n.displayOverload}'
        : l10n.displayValueSemantics(l10n.spokenUnit(_quantity, f.unitText), f.segmentText);
    // Doplnění do hintu: label zůstává krátký, aby se při každé změně hodnoty
    // neohlašoval celý popis displeje znovu a bez duplicit
    final rangeText = _autoRange ? l10n.rangeAuto : (f.usedRange?.label ?? l10n.rangeManual);
    final settling = _realistic.enabled &&
        DateTime.now().difference(_lastChangeTime).inMilliseconds < _realistic.settlingMs;
    final displayHint = settling
        ? '${l10n.rangeLabel} $rangeText, ${_displayType.labelCs}, ${l10n.settling}'
        : '${l10n.rangeLabel} $rangeText, ${_displayType.labelCs}';

    // CallbackShortcuts zajistí, že zkratky fungují i když má fokus TextField/Chip/Dropdown
    final shortcuts = <SingleActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.escape): _clear,
      const SingleActivator(LogicalKeyboardKey.delete): _clear,
      const SingleActivator(LogicalKeyboardKey.arrowUp): () => _stepValue(1),
      const SingleActivator(LogicalKeyboardKey.arrowDown): () => _stepValue(-1),
      const SingleActivator(LogicalKeyboardKey.pageUp): () => _cycleRange(1),
      const SingleActivator(LogicalKeyboardKey.pageDown): () => _cycleRange(-1),
      const SingleActivator(LogicalKeyboardKey.f1): _showHelp,
      const SingleActivator(LogicalKeyboardKey.comma, control: true): _showSettings,
      const SingleActivator(LogicalKeyboardKey.keyT, control: true): () {
        final next = widget.themeMode == ThemeMode.light ? ThemeMode.dark : widget.themeMode == ThemeMode.dark ? ThemeMode.system : ThemeMode.light;
        widget.onThemeModeChanged(next);
        final name = next == ThemeMode.light ? l10n.themeLight : next == ThemeMode.dark ? l10n.themeDark : l10n.themeSystem;
        speak(l10n.themeChanged(name), force: true);
      },
      const SingleActivator(LogicalKeyboardKey.digit1, control: true): () => _setDisplayType(MultimeterDisplayType.c1999),
      const SingleActivator(LogicalKeyboardKey.digit2, control: true): () => _setDisplayType(MultimeterDisplayType.c3999),
      const SingleActivator(LogicalKeyboardKey.digit3, control: true): () => _setDisplayType(MultimeterDisplayType.c5999),
      const SingleActivator(LogicalKeyboardKey.digit4, control: true): () => _setDisplayType(MultimeterDisplayType.c9999),
      const SingleActivator(LogicalKeyboardKey.digit5, control: true): () => _setDisplayType(MultimeterDisplayType.c19999),
      const SingleActivator(LogicalKeyboardKey.keyM): _toggleAuto,
      const SingleActivator(LogicalKeyboardKey.keyV): () => _setQuantity(MeasurementQuantity.voltage),
      const SingleActivator(LogicalKeyboardKey.keyA): () => _setQuantity(MeasurementQuantity.current),
      const SingleActivator(LogicalKeyboardKey.keyR): () => _setQuantity(MeasurementQuantity.resistance),
      const SingleActivator(LogicalKeyboardKey.keyC): () => _setQuantity(MeasurementQuantity.capacitance),
      const SingleActivator(LogicalKeyboardKey.keyF): () => _setQuantity(MeasurementQuantity.frequency),
      const SingleActivator(LogicalKeyboardKey.keyT): () => _setQuantity(MeasurementQuantity.temperature),
      const SingleActivator(LogicalKeyboardKey.keyD): () => _setQuantity(MeasurementQuantity.diode),
      const SingleActivator(LogicalKeyboardKey.keyK): () => _setQuantity(MeasurementQuantity.continuity),
    };

    return CallbackShortcuts(
      bindings: shortcuts,
      child: Focus(
        focusNode: _scopeNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: FocusTraversalGroup(
          policy: WidgetOrderTraversalPolicy(),
          child: Scaffold(
          appBar: AppBar(
            title: Text(l10n.appTitle),
            actions: [
              Semantics(
                button: true,
                label: l10n.helpTooltip,
                child: IconButton(icon: const Icon(Icons.help_outline), onPressed: _showHelp, tooltip: l10n.helpTooltip),
              ),
              Semantics(
                button: true,
                label: l10n.settingsTooltip,
                child: IconButton(icon: const Icon(Icons.settings), onPressed: _showSettings, tooltip: l10n.settingsTooltip),
              ),
            ],
          ),
          body: SingleChildScrollView(
            controller: _scrollCtrl,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Displej – musí být čitelný pro čtečku jako jeden prvek s liveRegion
                Semantics(
                  header: true,
                  liveRegion: true,
                  container: true,
                  readOnly: true,
                  label: '${l10n.displayLabel}, $displaySemantics',
                  hint: displayHint,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark ? Colors.black : const Color(0xFF111111),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade700, width: 2),
                    ),
                    child: Column(
                      children: [
                        // hlavní segment
                        ExcludeSemantics(
                          child: Center(
                            child: CustomSegmentDisplay(
                              value: f.segmentText,
                              characterCount: _displayType.digitCount,
                              size: 32,
                              enabledColor: Colors.redAccent,
                              disabledColor: const Color(0x30FF5252),
                            ),
                          ),
                        ),
                        if (_realistic.bargraphEnabled) ...[
                          const SizedBox(height: 12),
                          BargraphWidget(
                            fraction: RealisticDisplayController.bargraphFraction(f, _displayType),
                            segmentCount: _realistic.bargraphSegments.count,
                            enabledColor: Colors.redAccent,
                            disabledColor: const Color(0x30FF5252),
                            isOverload: f.isOverload,
                            blinkOn: _blinkOn,
                            onAnnounce: _announceBargraph,
                            onSonify: _realistic.bargraphSonification
                                ? (frac) {
                                    _beep.playBargraphTone(frac);
                                  }
                                : null,
                          ),
                        ],
                        const SizedBox(height: 8),
                        // jednotka + rozsah + čtení/s – jen pro vidící,
                        // pro čtečku je informace v labelu/hintu displeje
                        ExcludeSemantics(
                          child: Text(
                            '${f.unitText}  •  $rangeText  •  ${_displayType.labelCs}  •  ${_realistic.readingRateHz.toStringAsFixed(1)} S/s',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.redAccent.shade100, fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (settling)
                          ExcludeSemantics(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(l10n.settling, style: TextStyle(color: Colors.amberAccent.shade100, fontSize: 11)),
                            ),
                          ),
                        if (f.isOverload)
                          ExcludeSemantics(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(l10n.displayOverload, style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Vstup hodnoty – neduplikovat Semantics, využít InputDecoration + textField flag
                TextField(
                  focusNode: _inputFocus,
                  controller: _inputCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  decoration: InputDecoration(
                    labelText: l10n.inputLabel,
                    hintText: l10n.inputHint,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(icon: const Icon(Icons.clear), onPressed: _clear, tooltip: l10n.cleared),
                  ),
                  onChanged: _onInputChanged,
                  onSubmitted: (_) => _scopeNode.requestFocus(),
                ),
                const SizedBox(height: 12),
                // Rychlé krokování – label pro čtečku, bez duplicitní oobalení
                Row(
                  children: [
                    Expanded(child: Semantics(button:true, label: l10n.decreaseValue, child: ElevatedButton(onPressed: ()=>_stepValue(-1), child: const Icon(Icons.remove)))) ,
                    const SizedBox(width: 12),
                    Expanded(child: Semantics(button:true, label: l10n.increaseValue, child: ElevatedButton(onPressed: ()=>_stepValue(1), child: const Icon(Icons.add)))) ,
                  ],
                ),
                const SizedBox(height: 16),
                // Veličina - seznam tlačítek
                Semantics(header: true, child: Text(l10n.settingsQuantity, style: Theme.of(context).textTheme.titleMedium)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: MeasurementQuantity.values.map((q) {
                    final selected = q == _quantity;
                    String label;
                    switch (q) {
                      case MeasurementQuantity.voltage: label = l10n.quantityVoltage; break;
                      case MeasurementQuantity.current: label = l10n.quantityCurrent; break;
                      case MeasurementQuantity.resistance: label = l10n.quantityResistance; break;
                      case MeasurementQuantity.capacitance: label = l10n.quantityCapacitance; break;
                      case MeasurementQuantity.frequency: label = l10n.quantityFrequency; break;
                      case MeasurementQuantity.temperature: label = l10n.quantityTemperature; break;
                      case MeasurementQuantity.diode: label = l10n.quantityDiode; break;
                      case MeasurementQuantity.continuity: label = l10n.quantityContinuity; break;
                    }
                    return ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      tooltip: selected ? '$label, vybráno' : label,
                      onSelected: (_) => _setQuantity(q),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                // Rozsah
                Semantics(header:true, child: Text('${l10n.rangeLabel}: ${_autoRange ? l10n.rangeAuto : l10n.rangeManual}', style: Theme.of(context).textTheme.titleMedium)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(label: Text(l10n.rangeAuto), selected: _autoRange, onSelected: (_)=>_toggleAuto()),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: '${l10n.rangeLabel}, ${l10n.rangeManual}',
                        hint: 'Poklepejte pro výběr rozsahu',
                        child: DropdownButton<RangeOption>(
                          isExpanded: true,
                          value: _manualRange,
                          hint: Text(l10n.rangeManual),
                          items: QuantityRanges.forQuantity(_quantity).map((r) => DropdownMenuItem(value: r, child: Text(r.label))).toList(),
                          onChanged: (v){ if(v!=null) { setState((){ _manualRange=v; _autoRange=false;}); _savePrefs(); _beep.playChange(); _handleOverloadBeep(); } },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(button:true, label: 'PageUp/PageDown rozsah', child: IconButton(icon: const Icon(Icons.swap_vert), onPressed: ()=>_cycleRange(1), tooltip: 'Další rozsah')),
                  ],
                ),
                const SizedBox(height: 8),
                Text(l10n.helpText, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey)),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _SettingsDialog extends StatelessWidget {
  final MultimeterDisplayType displayType;
  final MeasurementQuantity quantity;
  final bool autoRange;
  final RangeOption? manualRange;
  final ThemeMode themeMode;
  final bool ttsEnabled;
  final bool beepEnabled;
  final BeepMode beepMode;
  final double beepPeriodSec;
  final bool engineeringScaling;
  final ScreenReaderMode screenReaderMode;
  final RealisticConfig realistic;
  final ValueChanged<MultimeterDisplayType> onDisplayType;
  final ValueChanged<MeasurementQuantity> onQuantity;
  final ValueChanged<bool> onAuto;
  final ValueChanged<RangeOption> onRange;
  final ValueChanged<ThemeMode> onTheme;
  final ValueChanged<bool> onTts;
  final ValueChanged<bool> onBeepEnabled;
  final ValueChanged<BeepMode> onBeepMode;
  final ValueChanged<double> onBeepPeriod;
  final ValueChanged<double> onBeepPeriodDelta;
  final ValueChanged<bool> onEngineeringScaling;
  final ValueChanged<ScreenReaderMode> onScreenReader;
  final ValueChanged<RealisticConfig> onRealisticChanged;
  final ValueChanged<double> onReadingRateDelta;

  const _SettingsDialog({
    required this.displayType,
    required this.quantity,
    required this.autoRange,
    required this.manualRange,
    required this.themeMode,
    required this.ttsEnabled,
    required this.beepEnabled,
    required this.beepMode,
    required this.beepPeriodSec,
    required this.engineeringScaling,
    required this.screenReaderMode,
    required this.realistic,
    required this.onDisplayType,
    required this.onQuantity,
    required this.onAuto,
    required this.onRange,
    required this.onTheme,
    required this.onTts,
    required this.onBeepEnabled,
    required this.onBeepMode,
    required this.onBeepPeriod,
    required this.onBeepPeriodDelta,
    required this.onEngineeringScaling,
    required this.onScreenReader,
    required this.onRealisticChanged,
    required this.onReadingRateDelta,
  });

  Widget _stepperRow(BuildContext context, {required String label, required String value, required VoidCallback onDec, required VoidCallback onInc, String? decLabel, String? incLabel}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
          Semantics(button:true, label: decLabel ?? 'Snížit $label', child: IconButton(icon: const Icon(Icons.remove), onPressed: onDec, tooltip: decLabel)),
          Semantics(label: '$label $value', child: Text(value, style: const TextStyle(fontWeight: FontWeight.bold))),
          Semantics(button:true, label: incLabel ?? 'Zvýšit $label', child: IconButton(icon: const Icon(Icons.add), onPressed: onInc, tooltip: incLabel)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      // semanticLabel = název trasy pro čtečku: „Nastavení“ místo „Upozornění“
      semanticLabel: l10n.settingsTitle,
      title: Semantics(header:true, child: Text(l10n.settingsTitle)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header:true, child: Text(l10n.settingsDisplayType, style: const TextStyle(fontWeight: FontWeight.bold))),
            ...MultimeterDisplayType.values.map((t) => RadioListTile<MultimeterDisplayType>(
              title: Text(t.labelCs),
              value: t,
              groupValue: displayType,
              onChanged: (v){ if(v!=null) onDisplayType(v); },
            )),
            const Divider(),
            Semantics(header:true, child: Text(l10n.settingsQuantity, style: const TextStyle(fontWeight: FontWeight.bold))),
            ...MeasurementQuantity.values.map((q){
              String lab;
              switch(q){ case MeasurementQuantity.voltage: lab=l10n.quantityVoltage; break; case MeasurementQuantity.current: lab=l10n.quantityCurrent; break; case MeasurementQuantity.resistance: lab=l10n.quantityResistance; break; case MeasurementQuantity.capacitance: lab=l10n.quantityCapacitance; break; case MeasurementQuantity.frequency: lab=l10n.quantityFrequency; break; case MeasurementQuantity.temperature: lab=l10n.quantityTemperature; break; case MeasurementQuantity.diode: lab=l10n.quantityDiode; break; case MeasurementQuantity.continuity: lab=l10n.quantityContinuity; break; }
              return RadioListTile<MeasurementQuantity>(title: Text(lab), value: q, groupValue: quantity, onChanged: (v){ if(v!=null) onQuantity(v);});
            }),
            const Divider(),
            SwitchListTile(title: Text(l10n.rangeAuto), value: autoRange, onChanged: onAuto),
            if (autoRange)
              SwitchListTile(title: Text(engineeringScaling ? l10n.engineeringScalingOn : l10n.engineeringScalingOff), subtitle: Text(l10n.engineeringScalingTitle), value: engineeringScaling, onChanged: onEngineeringScaling),
            if(!autoRange)
              DropdownButton<RangeOption>(
                isExpanded: true,
                value: manualRange,
                items: QuantityRanges.forQuantity(quantity).map((r)=> DropdownMenuItem(value:r, child:Text(r.label))).toList(),
                onChanged: (v){ if(v!=null) onRange(v);},
              ),
            const Divider(),
            Semantics(header:true, child: Text('Realistické zobrazení', style: const TextStyle(fontWeight: FontWeight.bold))),
            SwitchListTile(title: const Text('Realistické zobrazení'), subtitle: const Text('Jitter, settling, přeskakování'), value: realistic.enabled, onChanged: (v){ onRealisticChanged(realistic.copyWith(enabled: v)); }),
            if (realistic.enabled) ...[
              _stepperRow(context, label: 'Čtení za sekundu', value: '${realistic.readingRateHz.toStringAsFixed(1)} S/s', onDec: ()=>onReadingRateDelta(-0.5), onInc: ()=>onReadingRateDelta(0.5), decLabel: 'Snížit čtení za sekundu', incLabel: 'Zvýšit čtení za sekundu'),
              _stepperRow(context, label: 'Doba ustálení', value: '${(realistic.settlingMs/1000).toStringAsFixed(1)} s', onDec: (){ final nv = (realistic.settlingMs - 200).clamp(300, 1500); onRealisticChanged(realistic.copyWith(settlingMs: nv)); }, onInc: (){ final nv = (realistic.settlingMs + 200).clamp(300, 1500); onRealisticChanged(realistic.copyWith(settlingMs: nv)); }, decLabel: 'Zkrátit ustálení', incLabel: 'Prodloužit ustálení'),
              SwitchListTile(title: const Text('Kolísání poslední číslice'), value: realistic.jitterEnabled, onChanged: (v){ onRealisticChanged(realistic.copyWith(jitterEnabled: v)); }),
              if (realistic.jitterEnabled)
                _stepperRow(context, label: 'Rozkmit kolísání', value: '${realistic.jitterSpanCounts} digit', onDec: (){ final nv = (realistic.jitterSpanCounts - 1).clamp(1, 5); onRealisticChanged(realistic.copyWith(jitterSpanCounts: nv)); }, onInc: (){ final nv = (realistic.jitterSpanCounts + 1).clamp(1, 5); onRealisticChanged(realistic.copyWith(jitterSpanCounts: nv)); }, decLabel: 'Snížit kolísání', incLabel: 'Zvýšit kolísání'),
              SwitchListTile(title: const Text('Hunting autorange'), subtitle: const Text('Přeskakování rozsahů'), value: realistic.huntingEnabled, onChanged: (v){ onRealisticChanged(realistic.copyWith(huntingEnabled: v)); }),
            ],
            const Divider(),
            Semantics(header:true, child: Text('Bargraf', style: const TextStyle(fontWeight: FontWeight.bold))),
            SwitchListTile(title: const Text('Zobrazit bargraf'), value: realistic.bargraphEnabled, onChanged: (v){ onRealisticChanged(realistic.copyWith(bargraphEnabled: v)); }),
            if (realistic.bargraphEnabled) ...[
              const SizedBox(height: 8),
              Semantics(header:true, child: Text('Počet dílků', style: const TextStyle(fontWeight: FontWeight.w600))),
              ...BargraphSegments.values.map((s) => RadioListTile<BargraphSegments>(
                title: Text(s.labelCs),
                value: s,
                groupValue: realistic.bargraphSegments,
                onChanged: (v){ if(v!=null) onRealisticChanged(realistic.copyWith(bargraphSegments: v)); },
              )),
              SwitchListTile(title: const Text('Zvuková odezva bargrafu (tažení prstem)'), subtitle: const Text('Výška tónu podle výchylky při dotyku'), value: realistic.bargraphSonification, onChanged: (v){ onRealisticChanged(realistic.copyWith(bargraphSonification: v)); }),
              SwitchListTile(
                title: const Text('Automatická sonifikace bargrafu'),
                subtitle: const Text('Pípne automaticky při změně hodnoty, odděleně od pípání při OL'),
                value: realistic.bargraphAutoSonification,
                onChanged: (v){ onRealisticChanged(realistic.copyWith(bargraphAutoSonification: v)); },
              ),
            ],
            const Divider(),
            Semantics(header:true, child: Text(l10n.settingsTheme, style: const TextStyle(fontWeight: FontWeight.bold))),
            RadioListTile<ThemeMode>(title: Text(l10n.themeSystem), value: ThemeMode.system, groupValue: themeMode, onChanged: (v){ if(v!=null) onTheme(v);}),
            RadioListTile<ThemeMode>(title: Text(l10n.themeLight), value: ThemeMode.light, groupValue: themeMode, onChanged: (v){ if(v!=null) onTheme(v);}),
            RadioListTile<ThemeMode>(title: Text(l10n.themeDark), value: ThemeMode.dark, groupValue: themeMode, onChanged: (v){ if(v!=null) onTheme(v);}),
            const Divider(),
            SwitchListTile(title: Text(l10n.ttsEnabled), value: ttsEnabled, onChanged: onTts),
            const Divider(),
            Semantics(header:true, child: Text(l10n.beepTitle, style: const TextStyle(fontWeight: FontWeight.bold))),
            SwitchListTile(title: Text(beepEnabled ? l10n.beepEnabled : l10n.beepDisabled), value: beepEnabled, onChanged: onBeepEnabled),
            RadioListTile<BeepMode>(title: Text(l10n.beepModeSingle), value: BeepMode.single, groupValue: beepMode, onChanged: (v){ if(v!=null) onBeepMode(v);}),
            RadioListTile<BeepMode>(title: Text(l10n.beepModePeriodic), value: BeepMode.periodic, groupValue: beepMode, onChanged: (v){ if(v!=null) onBeepMode(v);}),
            if (beepMode == BeepMode.periodic)
              _stepperRow(context, label: l10n.beepPeriodLabel, value: '${beepPeriodSec.toStringAsFixed(1)} s', onDec: ()=>onBeepPeriodDelta(-0.5), onInc: ()=>onBeepPeriodDelta(0.5), decLabel: 'Zkrátit periodu pípání', incLabel: 'Prodloužit periodu pípání'),
            const Divider(),
            Semantics(header:true, child: Text('Režim čtečky', style: const TextStyle(fontWeight: FontWeight.bold))),
            RadioListTile<ScreenReaderMode>(title: Text(l10n.screenReaderAuto), value: ScreenReaderMode.auto, groupValue: screenReaderMode, onChanged: (v){ if(v!=null) onScreenReader(v);}),
            RadioListTile<ScreenReaderMode>(title: Text(l10n.screenReaderOn), value: ScreenReaderMode.on, groupValue: screenReaderMode, onChanged: (v){ if(v!=null) onScreenReader(v);}),
            RadioListTile<ScreenReaderMode>(title: Text(l10n.screenReaderOff), value: ScreenReaderMode.off, groupValue: screenReaderMode, onChanged: (v){ if(v!=null) onScreenReader(v);}),
          ],
        ),
      ),
      actions: [TextButton(onPressed: ()=>Navigator.pop(context), child: Text(l10n.close))],
    );
  }
}
