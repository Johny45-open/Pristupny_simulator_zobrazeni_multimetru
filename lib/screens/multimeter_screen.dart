import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';
import '../services/beep_service.dart';
import '../services/formatting_service.dart';
import '../widgets/seven_segment_display.dart';
import '../l10n/app_localizations.dart';

class MultimeterScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  const MultimeterScreen({super.key, required this.themeMode, required this.onThemeModeChanged});

  @override
  State<MultimeterScreen> createState() => _MultimeterScreenState();
}

class _MultimeterScreenState extends State<MultimeterScreen> with WidgetsBindingObserver {
  final FlutterTts _tts = FlutterTts();
  final FocusNode _mainFocus = FocusNode();
  final FocusNode _inputFocus = FocusNode();
  final TextEditingController _inputCtrl = TextEditingController(text: '0');
  final ScrollController _scrollCtrl = ScrollController();
  final BeepService _beep = BeepService();

  static const MethodChannel _accChannel = MethodChannel('com.example.mluvici_kalkulacka/accessibility');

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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshAccessibility();
    _initTts();
    _loadPrefs();
    WidgetsBinding.instance.addPostFrameCallback((_) => _mainFocus.requestFocus());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _mainFocus.dispose();
    _inputFocus.dispose();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    _debounceSpeak?.cancel();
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
      });
      _beep.configure(enabled: _beepEnabled, mode: _beepMode, period: Duration(milliseconds: (_beepPeriodSec * 1000).round()));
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
    } catch (_) {}
  }

  void _handleOverloadBeep() {
    final f = _formatted;
    final now = f.isOverload;
    if (now && !_prevOverload) {
      // přechod do OL/-OL - pípnout okamžitě (stejný tón pro obě dle bodu 3)
      _beep.playOverloadSingle();
      if (_beepMode == BeepMode.periodic) {
        _beep.startPeriodic(isStillOverload: () => _formatted.isOverload);
      }
    } else if (!now && _prevOverload) {
      _beep.stopPeriodic();
    }
    // pokud se změnila perioda za běhu, restartovat timer
    if (now && _beepMode == BeepMode.periodic && _beep.period.inMilliseconds != (_beepPeriodSec * 1000).round()) {
      _beep.configure(enabled: _beepEnabled, mode: _beepMode, period: Duration(milliseconds: (_beepPeriodSec * 1000).round()));
      _beep.startPeriodic(isStillOverload: () => _formatted.isOverload);
    }
    _prevOverload = now;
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
    try {
      final r = await _accChannel.invokeMethod<bool>('isTalkBackEnabled');
      if (r != null && mounted) setState(() => _accessibleNavigation = r);
    } catch (_) {
      if (mounted) {
        setState(() => _accessibleNavigation = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.accessibleNavigation);
      }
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
    return FormattingService.format(
      rawValue: _rawValue,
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
      _rawValue = 0;
      return;
    }
    final v = double.tryParse(norm);
    if (v != null) _rawValue = v;
  }

  void _onInputChanged(String s) {
    setState(() {
      _inputText = s;
      _parseInput(s);
    });
    _handleOverloadBeep();
    _debounceSpeak?.cancel();
    _debounceSpeak = Timer(const Duration(milliseconds: 400), () {
      final f = _formatted;
      if (f.isOverload) {
        speak(f.isNegativeOverload ? 'Mínus OL, přetečení, ${f.unitText}' : 'OL, přetečení, ${f.unitText}', force: true);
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
    _mainFocus.requestFocus();
  }

  void _setDisplayType(MultimeterDisplayType t) {
    setState(() => _displayType = t);
    _savePrefs();
    _beep.playChange();
    _handleOverloadBeep();
    final l10n = AppLocalizations.of(context)!;
    speak(l10n.displayTypeChanged(t.labelCs), force: true);
    _mainFocus.requestFocus();
  }

  void _toggleAuto() {
    setState(() => _autoRange = !_autoRange);
    _savePrefs();
    _beep.playChange();
    _handleOverloadBeep();
    final l10n = AppLocalizations.of(context)!;
    if (_autoRange) {
      speak(l10n.autoEnabled, force: true);
    } else {
      final r = _manualRange?.label ?? '';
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
    _savePrefs();
    _beep.playChange();
    _handleOverloadBeep();
    final l10n = AppLocalizations.of(context)!;
    speak(l10n.rangeChanged(ranges[idx].label), force: true);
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
    _handleOverloadBeep();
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
    });
    _handleOverloadBeep();
    speak(AppLocalizations.of(context)!.cleared, force: true);
  }

  void _handleKey(KeyEvent e) {
    if (e is! KeyDownEvent) return;
    final isCtrl = HardwareKeyboard.instance.isControlPressed;
    final isShift = HardwareKeyboard.instance.isShiftPressed;
    final char = e.character;

    if (_isScreenReaderActive && char != null && !isCtrl) {
      if (RegExp(r'^[0-9.,\-]$').hasMatch(char)) {
        // povolit čísla
      } else {
        return;
      }
    }

    // Oprava duplicity 1->11: pokud má fokus TextField, nechat jeho nativní onChanged
    // a nezpracovávat číslice/Backspace znovu přes _mainFocus
    final textFieldFocused = _inputFocus.hasFocus;
    if (textFieldFocused) {
      if (char != null && RegExp(r'^[0-9.\-]$').hasMatch(char == ',' ? '.' : char)) return;
      if (e.logicalKey == LogicalKeyboardKey.backspace) return;
    }

    if (e.logicalKey == LogicalKeyboardKey.escape || e.logicalKey == LogicalKeyboardKey.delete) {
      _clear();
      return;
    }
    if (e.logicalKey == LogicalKeyboardKey.backspace) {
      // edituj input
      if (_inputText.isNotEmpty) {
        final next = _inputText.substring(0, _inputText.length - 1);
        setState(() {
          _inputText = next.isEmpty ? '0' : next;
          _inputCtrl.text = _inputText;
          _inputCtrl.selection = TextSelection.collapsed(offset: _inputCtrl.text.length);
          _parseInput(_inputText);
        });
        speak(AppLocalizations.of(context)!.deleted);
      }
      return;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowUp) {
      _stepValue(1);
      return;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowDown) {
      _stepValue(-1);
      return;
    }
    if (e.logicalKey == LogicalKeyboardKey.pageUp) {
      _cycleRange(1);
      return;
    }
    if (e.logicalKey == LogicalKeyboardKey.pageDown) {
      _cycleRange(-1);
      return;
    }
    if (e.logicalKey == LogicalKeyboardKey.f1) {
      _showHelp();
      return;
    }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.comma) {
      _showSettings();
      return;
    }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.keyT) {
      final next = widget.themeMode == ThemeMode.light ? ThemeMode.dark : widget.themeMode == ThemeMode.dark ? ThemeMode.system : ThemeMode.light;
      widget.onThemeModeChanged(next);
      final l10n = AppLocalizations.of(context)!;
      String name = next == ThemeMode.light ? l10n.themeLight : next == ThemeMode.dark ? l10n.themeDark : l10n.themeSystem;
      speak(l10n.themeChanged(name), force: true);
      return;
    }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.digit1) { _setDisplayType(MultimeterDisplayType.c1999); return; }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.digit2) { _setDisplayType(MultimeterDisplayType.c3999); return; }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.digit3) { _setDisplayType(MultimeterDisplayType.c5999); return; }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.digit4) { _setDisplayType(MultimeterDisplayType.c9999); return; }
    if (isCtrl && e.logicalKey == LogicalKeyboardKey.digit5) { _setDisplayType(MultimeterDisplayType.c19999); return; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyM) { _toggleAuto(); return; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyV) { _setQuantity(MeasurementQuantity.voltage); return; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyA) { _setQuantity(MeasurementQuantity.current); return; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyR) { _setQuantity(MeasurementQuantity.resistance); return; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyC) { _setQuantity(MeasurementQuantity.capacitance); return; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyF) { _setQuantity(MeasurementQuantity.frequency); return; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyT) { _setQuantity(MeasurementQuantity.temperature); return; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyD) { _setQuantity(MeasurementQuantity.diode); return; }
    if (!isCtrl && e.logicalKey == LogicalKeyboardKey.keyK) { _setQuantity(MeasurementQuantity.continuity); return; }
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
      return;
    }

    if (char != null) {
      String c = char;
      if (c == ',') c = '.';
      if (RegExp(r'^[0-9.\-]$').hasMatch(c)) {
        // append
        String next;
        if (_inputText == '0' && c != '.' && c != '-') next = c == '-' ? '-' : c;
        else next = _inputText + c;
        // validace: jen jedna tečka, mínus jen na začátku
        if (RegExp(r'.*\..*\.').hasMatch(next)) return;
        if (next.indexOf('-', 1) != -1) return;
        setState(() {
          _inputText = next;
          _inputCtrl.text = next;
          _inputCtrl.selection = TextSelection.collapsed(offset: next.length);
          _parseInput(next);
        });
        _handleOverloadBeep();
        return;
      }
    }
  }

  void _showHelp() {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Semantics(header: true, child: Text(l10n.helpTitle)),
        content: SingleChildScrollView(child: Text(l10n.helpText)),
        actions: [TextButton(onPressed: () { Navigator.pop(c); _mainFocus.requestFocus(); }, child: Text(l10n.close))],
      ),
    );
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
        onDisplayType: (v) { setState(()=>_displayType=v); _savePrefs(); Navigator.pop(ctx); _mainFocus.requestFocus(); speak(l10n.displayTypeChanged(v.labelCs), force:true); },
        onQuantity: (v){ _setQuantity(v); Navigator.pop(ctx); },
        onAuto: (v){ setState(()=>_autoRange=v); _savePrefs(); _handleOverloadBeep(); Navigator.pop(ctx); },
        onRange: (v){ setState((){ _manualRange=v; _autoRange=false; }); _savePrefs(); Navigator.pop(ctx); speak(l10n.rangeChanged(v.label), force:true); },
        onTheme: (v){ widget.onThemeModeChanged(v); Navigator.pop(ctx); },
        onTts: (v){ setState(()=>_ttsEnabled=v); _savePrefs(); Navigator.pop(ctx); },
        onBeepEnabled: (v){ setState(()=>_beepEnabled=v); _beep.configure(enabled: v, mode: _beepMode, period: Duration(milliseconds: (_beepPeriodSec*1000).round())); _savePrefs(); Navigator.pop(ctx); },
        onBeepMode: (v){ setState(()=>_beepMode=v); _beep.configure(enabled: _beepEnabled, mode: v, period: Duration(milliseconds: (_beepPeriodSec*1000).round())); _savePrefs(); if(v==BeepMode.periodic && _formatted.isOverload) _beep.startPeriodic(isStillOverload: ()=>_formatted.isOverload); else _beep.stopPeriodic(); Navigator.pop(ctx); },
        onBeepPeriod: (v){ setState(()=>_beepPeriodSec=v); _beep.configure(enabled: _beepEnabled, mode: _beepMode, period: Duration(milliseconds: (v*1000).round())); _savePrefs(); Navigator.pop(ctx); },
        onEngineeringScaling: (v){ setState(()=>_engineeringScaling=v); _savePrefs(); _handleOverloadBeep(); Navigator.pop(ctx); },
        onScreenReader: (v){ setState(()=>_screenReaderMode=v); _savePrefs(); Navigator.pop(ctx); },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final f = _formatted;
    final displaySemantics = f.isOverload
        ? (f.isNegativeOverload ? l10n.minusOverloadShort : l10n.overloadShort) + ', ' + l10n.displayOverload
        : l10n.displayValueSemantics(f.unitText, f.segmentText);

    return KeyboardListener(
      focusNode: _mainFocus,
      onKeyEvent: _handleKey,
      child: FocusTraversalGroup(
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
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Displej
                Semantics(
                  header: true,
                  liveRegion: true,
                  label: '${l10n.displayLabel}, $displaySemantics',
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
                        const SizedBox(height: 8),
                        // jednotka + rozsah
                        Text(
                          '${f.unitText}  •  ${_autoRange ? l10n.rangeAuto : f.usedRange?.label ?? ''}  •  ${_displayType.labelCs}',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.redAccent.shade100, fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        if (f.isOverload)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(l10n.displayOverload, style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Vstup hodnoty
                Semantics(
                  label: '${l10n.inputLabel}, ${l10n.inputHint}',
                  child: TextField(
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
                    onSubmitted: (_) => _mainFocus.requestFocus(),
                  ),
                ),
                const SizedBox(height: 12),
                // Rychlé krokování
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
                    return Semantics(
                      button: true,
                      selected: selected,
                      label: selected ? '$label, vybráno' : label,
                      child: ChoiceChip(
                        label: Text(label),
                        selected: selected,
                        onSelected: (_) => _setQuantity(q),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                // Rozsah
                Semantics(header:true, child: Text('${l10n.rangeLabel}: ${_autoRange ? l10n.rangeAuto : l10n.rangeManual}', style: Theme.of(context).textTheme.titleMedium)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Semantics(button:true, label: l10n.rangeAuto, child: ChoiceChip(label: Text(l10n.rangeAuto), selected: _autoRange, onSelected: (_)=>_toggleAuto())),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButton<RangeOption>(
                        isExpanded: true,
                        value: _manualRange,
                        hint: Text(l10n.rangeManual),
                        items: QuantityRanges.forQuantity(_quantity).map((r) => DropdownMenuItem(value: r, child: Text(r.label))).toList(),
                        onChanged: (v){ if(v!=null) { setState((){ _manualRange=v; _autoRange=false;}); _savePrefs(); _beep.playChange(); _handleOverloadBeep(); } },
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
  final ValueChanged<MultimeterDisplayType> onDisplayType;
  final ValueChanged<MeasurementQuantity> onQuantity;
  final ValueChanged<bool> onAuto;
  final ValueChanged<RangeOption> onRange;
  final ValueChanged<ThemeMode> onTheme;
  final ValueChanged<bool> onTts;
  final ValueChanged<bool> onBeepEnabled;
  final ValueChanged<BeepMode> onBeepMode;
  final ValueChanged<double> onBeepPeriod;
  final ValueChanged<bool> onEngineeringScaling;
  final ValueChanged<ScreenReaderMode> onScreenReader;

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
    required this.onDisplayType,
    required this.onQuantity,
    required this.onAuto,
    required this.onRange,
    required this.onTheme,
    required this.onTts,
    required this.onBeepEnabled,
    required this.onBeepMode,
    required this.onBeepPeriod,
    required this.onEngineeringScaling,
    required this.onScreenReader,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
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
              ListTile(
                title: Text(l10n.beepPeriodLabel),
                subtitle: Slider(
                  min: 1.0, max: 5.0, divisions: 8,
                  value: beepPeriodSec.clamp(1.0, 5.0),
                  label: l10n.beepPeriod(beepPeriodSec.toStringAsFixed(1)),
                  onChanged: (v){ onBeepPeriod((v*2).round()/2); },
                ),
                trailing: Text('${beepPeriodSec.toStringAsFixed(1)} s'),
              ),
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
