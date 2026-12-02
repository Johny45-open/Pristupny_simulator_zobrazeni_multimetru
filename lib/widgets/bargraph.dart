import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BargraphWidget extends StatelessWidget {
  final double fraction; // 0..1
  final int segmentCount; // 20/40/60
  final Color enabledColor;
  final Color disabledColor;
  final bool isOverload;
  final bool blinkOn; // pro OL blikání
  final VoidCallback? onAnnounce;
  final Function(double fraction)? onSonify; // pro drag

  const BargraphWidget({
    super.key,
    required this.fraction,
    required this.segmentCount,
    this.enabledColor = Colors.redAccent,
    this.disabledColor = const Color(0x30FF5252),
    this.isOverload = false,
    this.blinkOn = true,
    this.onAnnounce,
    this.onSonify,
  });

  @override
  Widget build(BuildContext context) {
    final active = (fraction * segmentCount).round().clamp(0, segmentCount);
    final pct = (fraction * 100).round();

    final semanticsLabel = isOverload
        ? 'Bargraf přetečení, mimo rozsah'
        : 'Bargraf $active z $segmentCount dílků, $pct procent rozsahu';

    return Semantics(
      container: true,
      slider: true,
      label: semanticsLabel,
      hint: 'Přejeďte prstem po bargrafu pro poslech výšky tónu, dvojité poklepání ohlásí hodnotu',
      value: '$pct %',
      increasedValue: '${(pct + 5).clamp(0, 100)} %',
      decreasedValue: '${(pct - 5).clamp(0, 100)} %',
      onIncrease: () {
        // TalkBack swipe – přehraj tón posunu + ohlas
        if (onSonify != null) onSonify!(((pct + 5).clamp(0, 100) / 100).toDouble());
        if (onAnnounce != null) onAnnounce!();
      },
      onDecrease: () {
        if (onSonify != null) onSonify!(((pct - 5).clamp(0, 100) / 100).toDouble());
        if (onAnnounce != null) onAnnounce!();
      },
      onTap: onAnnounce,
      child: GestureDetector(
        onPanUpdate: (details) {
          if (onSonify == null) return;
          final box = context.findRenderObject() as RenderBox?;
          if (box == null) return;
          final local = box.globalToLocal(details.globalPosition);
          final f = (local.dx / box.size.width).clamp(0.0, 1.0);
          onSonify!(f);
        },
        onPanStart: (details) {
          if (onSonify == null) return;
          final box = context.findRenderObject() as RenderBox?;
          if (box == null) return;
          final local = box.globalToLocal(details.globalPosition);
          final f = (local.dx / box.size.width).clamp(0.0, 1.0);
          onSonify!(f);
        },
        onTapDown: (details) {
          if (onSonify == null) return;
          final box = context.findRenderObject() as RenderBox?;
          if (box == null) return;
          final local = box.globalToLocal(details.globalPosition);
          final f = (local.dx / box.size.width).clamp(0.0, 1.0);
          onSonify!(f);
        },
        child: Column(
          children: [
            // vizuál
            ExcludeSemantics(
              child: SizedBox(
                height: 18,
                child: Row(
                  children: List.generate(segmentCount, (i) {
                    final isActive = i < active;
                    // při OL blikání
                    final showActive = isOverload ? (blinkOn && isActive) : isActive;
                    return Expanded(
                      child: Container(
                        margin: EdgeInsets.only(right: i == segmentCount - 1 ? 0 : 2),
                        decoration: BoxDecoration(
                          color: showActive ? enabledColor : disabledColor,
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 4),
            // stupnice pro vidící, skrytá pro čtečku
            ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('0', style: TextStyle(color: Colors.redAccent.shade100, fontSize: 10)),
                  Text('$segmentCount', style: TextStyle(color: Colors.redAccent.shade100, fontSize: 10)),
                ],
              ),
            ),
            // tlačítko pro nevidomé – ohlásit
            if (onAnnounce != null)
              Semantics(
                button: true,
                label: 'Ohlásit bargraf',
                child: TextButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    onAnnounce!();
                  },
                  icon: const Icon(Icons.volume_up, size: 18),
                  label: const Text('Ohlásit bargraf'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.redAccent.shade100,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: const Size(0, 32),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
