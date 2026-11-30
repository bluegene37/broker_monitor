import 'package:flutter/material.dart';

// Gene - Nov, 12, 2026: Imported skeuomorphic hardware enclosure widgets for the startup splash console.
import 'skeuomorphic_widgets.dart';

/// A branded startup splash screen for Broker Monitor that pulses the app icon
/// and transitions smoothly once initialization completes.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    required this.onInitialized,
    this.initializationFuture,
    this.minDuration = const Duration(milliseconds: 900),
    super.key,
  });

  /// Callback invoked when initialization and minimum duration have elapsed.
  final VoidCallback onInitialized;

  /// Optional async task to await before dismissing the splash screen.
  final Future<void>? initializationFuture;

  /// Minimum duration to keep the splash screen visible for a smooth UX.
  final Duration minDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    _runInitialization();
  }

  Future<void> _runInitialization() async {
    final minWait = Future<void>.delayed(widget.minDuration);
    final taskWait = widget.initializationFuture ?? Future<void>.value();
    await Future.wait([minWait, taskWait]);
    if (mounted) {
      widget.onInitialized();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    /*
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
    */
    // Gene - Nov, 30, 2026: Wrapped SplashScreen inside NeumorphicBackground and aligned accents with NeumorphicPalette battery hues.
    final np = NeumorphicPalette.of(context);
    return NeumorphicBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      body: Center(
        // Gene - Nov, 12, 2026: Wrapped SplashScreen inside a skeuomorphic brushed-metal rackmount startup plaque with corner screws and glowing LED status lamp.
        child: SkeuoPanel(
          showScrews: true,
          padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 38),
          borderRadius: 18,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: _scaleAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SkeuoInsetWell(
                    padding: const EdgeInsets.all(8),
                    borderRadius: 28,
                    child: Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: colorScheme.primary.withValues(alpha: 0.25),
                            blurRadius: 22,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.asset(
                          'assets/app_icon.png',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: colorScheme.primaryContainer,
                            child: Icon(
                              Icons.monitor_heart_outlined,
                              size: 56,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  /*
                  const SkeuoLed(color: Color(0xFF10B981), size: 10),
                  */
                  // Gene - Nov, 30, 2026: Use NeumorphicPalette emerald accent for startup status LED.
                  SkeuoLed(color: np.accentEmerald, size: 10),
                  const SizedBox(width: 10),
                  Text(
                    'Broker Monitor',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Continuous broker & client endpoint health',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.hintColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 28),
              SkeuoLcdDisplay(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    /*
                    const Text(
                      'INITIALIZING TELEMETRY...',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: Color(0xFF5EEAD4),
                      ),
                    ),
                    */
                    // Gene - Nov, 30, 2026: Use JetBrains Mono and Sky-Blue LCD accent in SplashScreen telemetry status badge.
                    Text(
                      'INITIALIZING TELEMETRY...',
                      style: TextStyle(
                        fontFamily: kMonoFontFamily,
                        fontFamilyFallback: kMonoFontFallback,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: np.lcdPrimaryAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
