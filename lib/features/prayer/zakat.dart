part of '../../main.dart';

extension ZakatTool on Home {
  List<Widget> zakatTool() => [
    _ZakatCalculator(
      labels: _ZakatLabels(
        note: l.zakatNote,
        cash: l.zakatCash,
        gold: l.zakatGold,
        silver: l.zakatSilver,
        investments: l.zakatInvestments,
        debts: l.zakatDebts,
        nisab: l.zakatNisab,
        net: l.zakatNet,
        due: l.zakatDue,
        belowNisab: l.zakatBelowNisab,
        reset: l.reset,
      ),
    ),
  ];
}

class _ZakatLabels {
  const _ZakatLabels({
    required this.note,
    required this.cash,
    required this.gold,
    required this.silver,
    required this.investments,
    required this.debts,
    required this.nisab,
    required this.net,
    required this.due,
    required this.belowNisab,
    required this.reset,
  });

  final String note;
  final String cash;
  final String gold;
  final String silver;
  final String investments;
  final String debts;
  final String nisab;
  final String net;
  final String due;
  final String belowNisab;
  final String reset;
}

class _ZakatCalculator extends StatefulWidget {
  const _ZakatCalculator({required this.labels});
  final _ZakatLabels labels;

  @override
  State<_ZakatCalculator> createState() => _ZakatCalculatorState();
}

class _ZakatCalculatorState extends State<_ZakatCalculator> {
  final _cash = TextEditingController();
  final _gold = TextEditingController();
  final _silver = TextEditingController();
  final _investments = TextEditingController();
  final _debts = TextEditingController();
  final _nisab = TextEditingController();

  double _parse(TextEditingController c) {
    final cleaned = c.text.replaceAll(',', '').replaceAll(' ', '').trim();
    if (cleaned.isEmpty) return 0;
    final v = double.tryParse(cleaned);
    return (v == null || !v.isFinite || v < 0) ? 0 : v;
  }

  void _clearAll() {
    for (final c in [_cash, _gold, _silver, _investments, _debts, _nisab]) {
      c.clear();
    }
    setState(() {});
  }

  String _fmt(double v) => v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2);

  @override
  void dispose() {
    for (final c in [_cash, _gold, _silver, _investments, _debts, _nisab]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    final colors = theme.palette;
    final l = widget.labels;

    final cash = _parse(_cash);
    final gold = _parse(_gold);
    final silver = _parse(_silver);
    final investments = _parse(_investments);
    final debts = _parse(_debts);
    final nisab = _parse(_nisab);
    final gross = cash + gold + silver + investments;
    final net = math.max(0.0, gross - debts);
    final aboveNisab = nisab > 0 && net >= nisab;
    final due = aboveNisab ? net * 0.025 : 0.0;

    Widget numField(String label, TextEditingController controller) =>
        LifeField(
          controller: controller,
          label: label,
          hintText: '0',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
        );

    Widget summaryLine(
      String label,
      String value, {
      bool strong = false,
      Color? color,
    }) => Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
              color: color ?? colors.onSurface,
            ),
          ),
        ),
        Text(
          value,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: strong ? AppType.title : AppType.body,
            fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: color ?? colors.onSurface,
          ),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        // Result first — checkable arithmetic, tabular figures.
        ReadingPanel(
          tone: colors.primaryContainer,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              Text(
                l.due,
                style: theme.text.labelLarge.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
              Text(
                aboveNisab ? _fmt(due) : (nisab > 0 ? l.belowNisab : '0'),
                style: theme.text.displayMedium.copyWith(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: colors.onPrimaryContainer,
                ),
              ),
              const LifeDivider(),
              summaryLine(l.net, _fmt(net)),
              if (nisab > 0) summaryLine(l.nisab, _fmt(nisab)),
              if (debts > 0) summaryLine('− ${l.debts}', '− ${_fmt(debts)}'),
            ],
          ),
        ),

        // Inputs grouped on one clean surface (no box-per-input tax).
        ReadingPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [
              numField(l.cash, _cash),
              numField(l.gold, _gold),
              numField(l.silver, _silver),
              numField(l.investments, _investments),
              numField(l.debts, _debts),
              numField(l.nisab, _nisab),
              LifeButton(
                label: l.reset,
                kind: LifeButtonKind.text,
                onPressed: (gross == 0 && debts == 0 && nisab == 0)
                    ? null
                    : _clearAll,
              ),
            ],
          ),
        ),

        // Honest disclaimer: local estimate only, no payment collection.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LifeIcon(LifeIconId.info, size: 18, color: colors.onSurfaceVariant),
            const SizedBox(width: AppSpace.sm),
            Expanded(child: Text(l.note, style: theme.text.bodySmall)),
          ],
        ),
      ],
    );
  }
}
