part of '../../main.dart';

class Compass extends StatefulWidget {
  final double latitude, longitude, bearing;
  const Compass(this.latitude, this.longitude, this.bearing, {super.key});
  @override
  State<Compass> createState() => _CompassState();
}

class _CompassState extends State<Compass> with WidgetsBindingObserver {
  static const channel = EventChannel('life/heading');
  StreamSubscription<dynamic>? subscription;
  double? heading;
  bool live = false;
  Timer? timeout;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void stop() {
    generation++;
    subscription?.cancel();
    subscription = null;
    timeout?.cancel();
    live = false;
    heading = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && live) setState(stop);
  }

  void start() {
    setState(() => live = true);
    final token = ++generation;
    void failed() {
      if (!mounted || token != generation) return;
      setState(stop);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.unavailable)),
      );
    }

    timeout = Timer(const Duration(seconds: 4), failed);
    subscription = channel
        .receiveBroadcastStream([widget.latitude, widget.longitude])
        .listen(
          (event) {
            if (!mounted || token != generation) return;
            timeout?.cancel();
            timeout = Timer(const Duration(seconds: 3), failed);
            final value = event is num && event.isFinite
                ? event.toDouble()
                : null;
            if (value != heading) setState(() => heading = value);
          },
          onError: (_) => failed(),
          onDone: failed,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Semantics(
            label:
                '${l.qibla} · ${widget.bearing.toStringAsFixed(1)}° · '
                '${!live
                    ? l.manual
                    : heading == null
                    ? l.confidence
                    : l.trueNorth}',
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 284),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Transform.rotate(
                    angle: -(heading ?? 0) * math.pi / 180,
                    child: RepaintBoundary(
                      child: CustomPaint(painter: BearingDial(widget.bearing)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '${widget.bearing.toStringAsFixed(1)}°',
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w800,
            color: goldOnDark,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          !live
              ? l.manual
              : heading == null
              ? '${l.confidence}\n${l.manual}'
              : l.trueNorth,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          // Cream on the dark emerald dial card keeps AA contrast in both
          // themes; a tonal container merges into the gradient in dark mode.
          style: FilledButton.styleFrom(
            backgroundColor: cream,
            foregroundColor: green,
            minimumSize: const Size(48, 48),
          ),
          icon: Icon(
            live ? Icons.stop_circle_outlined : Icons.explore_outlined,
          ),
          onPressed: live ? () => setState(stop) : start,
          label: Text(live ? l.stop : l.live),
        ),
      ],
    );
  }
}
