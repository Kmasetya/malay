import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── Data class untuk setiap langkah tutorial ───
class TutorialStep {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final IconData icon;
  final Color iconColor;

  const TutorialStep({
    required this.targetKey,
    required this.title,
    required this.description,
    required this.icon,
    required this.iconColor,
  });
}

// ─── Service untuk menampilkan pop-up tutorial bertahap (multi-step onboarding) ───
class TutorialOverlay {
  /// Menampilkan tutorial multi-step. Hanya muncul pertama kali.
  static Future<void> showMultiStepTutorial({
    required BuildContext context,
    required String pageKey,
    required List<TutorialStep> steps,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'tutorial_shown_$pageKey';

    // Jika sudah pernah melihat tutorial untuk page ini, skip.
    if (prefs.getBool(key) == true) return;

    // Tunggu sebentar supaya widget sudah ter-render
    await Future.delayed(const Duration(milliseconds: 500));

    if (!context.mounted) return;

    // Tampilkan overlay full-screen
    final overlayState = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (ctx) => _TutorialOverlayWidget(
        steps: steps,
        onFinish: () {
          overlayEntry.remove();
          prefs.setBool(key, true);
        },
      ),
    );

    overlayState.insert(overlayEntry);
  }

  /// Menampilkan pop up tutorial tunggal (backward compatible).
  static Future<void> showPageTutorial({
    required BuildContext context,
    required String pageKey,
    required String title,
    required String description,
    required IconData icon,
    required Color iconColor,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'tutorial_shown_$pageKey';

    if (prefs.getBool(key) == true) return;

    await Future.delayed(const Duration(milliseconds: 300));
    if (!context.mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      builder: (dialogContext) => _SingleTutorialDialog(
        title: title,
        description: description,
        icon: icon,
        iconColor: iconColor,
        onGotIt: () {
          prefs.setBool(key, true);
          Navigator.of(dialogContext).pop();
        },
      ),
    );
  }

  /// Reset semua tutorial (berguna untuk debug)
  static Future<void> resetAllTutorials() async {
    final prefs = await SharedPreferences.getInstance();
    final keys =
        prefs.getKeys().where((k) => k.startsWith('tutorial_shown_'));
    for (String key in keys) {
      await prefs.remove(key);
    }
  }
}

// ══════════════════════════════════════════════════════════════
//  MULTI-STEP OVERLAY WIDGET
// ══════════════════════════════════════════════════════════════

class _TutorialOverlayWidget extends StatefulWidget {
  final List<TutorialStep> steps;
  final VoidCallback onFinish;

  const _TutorialOverlayWidget({
    required this.steps,
    required this.onFinish,
  });

  @override
  State<_TutorialOverlayWidget> createState() =>
      _TutorialOverlayWidgetState();
}

class _TutorialOverlayWidgetState extends State<_TutorialOverlayWidget>
    with SingleTickerProviderStateMixin {
  int _currentStep = 0;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;
  late Animation<double> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _scaleAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const ElasticOutCurve(0.85),
      ),
    );
    _slideAnim = Tween<double>(begin: 30, end: 0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _nextStep() async {
    await _animController.reverse();
    if (_currentStep < widget.steps.length - 1) {
      setState(() => _currentStep++);
      _animController.forward();
    } else {
      widget.onFinish();
    }
  }

  void _prevStep() async {
    if (_currentStep > 0) {
      await _animController.reverse();
      setState(() => _currentStep--);
      _animController.forward();
    }
  }

  void _skipAll() {
    _animController.reverse().then((_) => widget.onFinish());
  }

  // Cari posisi widget target dari GlobalKey
  Rect? _getTargetRect() {
    final key = widget.steps[_currentStep].targetKey;
    final renderBox =
        key.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return null;
    final position = renderBox.localToGlobal(Offset.zero);
    return Rect.fromLTWH(
      position.dx,
      position.dy,
      renderBox.size.width,
      renderBox.size.height,
    );
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_currentStep];
    final targetRect = _getTargetRect();
    final screenSize = MediaQuery.of(context).size;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // ── Background with spotlight hole ──
          if (targetRect != null)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _fadeAnim,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _SpotlightPainter(
                      targetRect: targetRect,
                      opacity: _fadeAnim.value * 0.75,
                      borderRadius: 16,
                      padding: 8,
                    ),
                  );
                },
              ),
            )
          else
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _fadeAnim,
                builder: (context, _) {
                  return Container(
                    color: Colors.black.withOpacity(
                      _fadeAnim.value * 0.75,
                    ),
                  );
                },
              ),
            ),

          // ── Tap barrier (prevents tapping on stuff behind) ──
          Positioned.fill(
            child: GestureDetector(onTap: () {}),
          ),

          // ── Spotlight ring decoration ──
          if (targetRect != null)
            AnimatedBuilder(
              animation: _fadeAnim,
              builder: (context, _) {
                return Positioned(
                  left: targetRect.left - 8,
                  top: targetRect.top - 8,
                  child: Opacity(
                    opacity: _fadeAnim.value,
                    child: Container(
                      width: targetRect.width + 16,
                      height: targetRect.height + 16,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: step.iconColor.withOpacity(0.7),
                          width: 2.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: step.iconColor.withOpacity(0.3),
                            blurRadius: 20,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

          // ── Tooltip card ──
          _buildTooltipCard(step, targetRect, screenSize),

          // ── Skip button (top-right) ──
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            right: 16,
            child: AnimatedBuilder(
              animation: _fadeAnim,
              builder: (context, _) {
                return Opacity(
                  opacity: _fadeAnim.value,
                  child: GestureDetector(
                    onTap: _skipAll,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                        ),
                      ),
                      child: const Text(
                        'Lewati',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTooltipCard(
    TutorialStep step,
    Rect? targetRect,
    Size screenSize,
  ) {
    // Tentukan posisi tooltip: di bawah atau di atas target
    bool showBelow = true;
    double top = 0;
    double left = 20;
    double right = 20;

    if (targetRect != null) {
      final spaceBelow = screenSize.height - targetRect.bottom;
      final spaceAbove = targetRect.top;

      if (spaceBelow > 280) {
        showBelow = true;
        top = targetRect.bottom + 20;
      } else if (spaceAbove > 280) {
        showBelow = false;
        top = targetRect.top - 280;
      } else {
        // Tampilkan di tengah screen
        top = screenSize.height / 2 - 130;
      }
    } else {
      top = screenSize.height / 2 - 130;
    }

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, _) {
        return Positioned(
          top: top + (showBelow ? _slideAnim.value : -_slideAnim.value),
          left: left,
          right: right,
          child: Opacity(
            opacity: _fadeAnim.value,
            child: Transform.scale(
              scale: _scaleAnim.value,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                    BoxShadow(
                      color: step.iconColor.withOpacity(0.1),
                      blurRadius: 40,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Progress indicator
                    _buildProgressBar(step),
                    const SizedBox(height: 16),

                    // Icon
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            step.iconColor.withOpacity(0.15),
                            step.iconColor.withOpacity(0.05),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        step.icon,
                        size: 28,
                        color: step.iconColor,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Title
                    Text(
                      step.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A),
                        height: 1.3,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Description
                    Text(
                      step.description,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: Color(0xFF757575),
                        fontWeight: FontWeight.w400,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Navigation buttons
                    _buildNavigationButtons(),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProgressBar(TutorialStep step) {
    return Row(
      children: [
        // Step indicator
        Text(
          '${_currentStep + 1} / ${widget.steps.length}',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: step.iconColor,
            decoration: TextDecoration.none,
          ),
        ),
        const SizedBox(width: 12),
        // Progress bar
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (_currentStep + 1) / widget.steps.length,
              backgroundColor: const Color(0xFFF0F0F0),
              valueColor: AlwaysStoppedAnimation<Color>(step.iconColor),
              minHeight: 4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavigationButtons() {
    final isLast = _currentStep == widget.steps.length - 1;
    final isFirst = _currentStep == 0;

    return Row(
      children: [
        // Tombol Kembali
        if (!isFirst)
          Expanded(
            child: GestureDetector(
              onTap: _prevStep,
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(23),
                ),
                child: const Center(
                  child: Text(
                    'Kembali',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF757575),
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (!isFirst) const SizedBox(width: 12),

        // Tombol Lanjut / Selesai
        Expanded(
          flex: isFirst ? 1 : 1,
          child: GestureDetector(
            onTap: _nextStep,
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isLast
                      ? [const Color(0xFF4CAF50), const Color(0xFF66BB6A)]
                      : [const Color(0xFF2D2D2D), const Color(0xFF424242)],
                ),
                borderRadius: BorderRadius.circular(23),
                boxShadow: [
                  BoxShadow(
                    color: isLast
                        ? const Color(0xFF4CAF50).withOpacity(0.3)
                        : Colors.black.withOpacity(0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isLast ? 'Mulai Sekarang!' : 'Lanjut',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    if (!isLast) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                    if (isLast) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  SPOTLIGHT PAINTER  – menggambar overlay gelap dengan lubang
// ══════════════════════════════════════════════════════════════

class _SpotlightPainter extends CustomPainter {
  final Rect targetRect;
  final double opacity;
  final double borderRadius;
  final double padding;

  _SpotlightPainter({
    required this.targetRect,
    required this.opacity,
    this.borderRadius = 16,
    this.padding = 8,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withOpacity(opacity);

    // Buat path layar penuh
    final fullPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    // Buat lubang di posisi target
    final holePath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            targetRect.left - padding,
            targetRect.top - padding,
            targetRect.width + padding * 2,
            targetRect.height + padding * 2,
          ),
          Radius.circular(borderRadius),
        ),
      );

    // Combine: full screen minus lubang
    final combinedPath = Path.combine(
      PathOperation.difference,
      fullPath,
      holePath,
    );

    canvas.drawPath(combinedPath, paint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.targetRect != targetRect ||
      oldDelegate.opacity != opacity;
}

// ══════════════════════════════════════════════════════════════
//  SINGLE TUTORIAL DIALOG (backward compatible)
// ══════════════════════════════════════════════════════════════

class _SingleTutorialDialog extends StatefulWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onGotIt;

  const _SingleTutorialDialog({
    required this.title,
    required this.description,
    required this.icon,
    required this.iconColor,
    required this.onGotIt,
  });

  @override
  State<_SingleTutorialDialog> createState() => _SingleTutorialDialogState();
}

class _SingleTutorialDialogState extends State<_SingleTutorialDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const ElasticOutCurve(0.9),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 40,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: widget.iconColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.icon,
                    size: 40,
                    color: widget.iconColor,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: Color(0xFF757575),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      _controller.reverse().then((_) => widget.onGotIt());
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2D2D2D),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: const Text(
                      'Paham, Lanjutkan!',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
