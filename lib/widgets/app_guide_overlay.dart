import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:spendly/utils/colors.dart';

class GuideStep {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final IconData icon;
  final Color? accentColor;
  final double borderRadius;
  final EdgeInsets targetPadding;

  const GuideStep({
    required this.targetKey,
    required this.title,
    required this.description,
    this.icon = Icons.lightbulb_outline_rounded,
    this.accentColor,
    this.borderRadius = 16.0,
    this.targetPadding = const EdgeInsets.all(6),
  });
}

class AppGuideTour {
  static final GetStorage _box = GetStorage();
  static const String _prefix = 'guide_seen_';
  static OverlayEntry? _activeEntry;
  static int _sessionToken = 0;

  static bool hasSeen(String tourId) => _box.read('$_prefix$tourId') == true;

  static void markSeen(String tourId) => _box.write('$_prefix$tourId', true);

  static void dismiss() {
    _sessionToken++;
    _activeEntry?.remove();
    _activeEntry = null;
  }

  static Future<void> showIfFirstTime({
    required BuildContext context,
    required String tourId,
    required List<GuideStep> steps,
    Duration delay = const Duration(milliseconds: 550),
  }) async {
    if (hasSeen(tourId) || steps.isEmpty) return;
    final token = ++_sessionToken;
    await Future.delayed(delay);
    if (!context.mounted || token != _sessionToken || hasSeen(tourId)) return;
    markSeen(tourId);
    await _launch(context: context, steps: steps, token: token);
  }

  static Future<void> start({
    required BuildContext context,
    required String tourId,
    required List<GuideStep> steps,
  }) async {
    if (steps.isEmpty) return;
    markSeen(tourId);
    final token = ++_sessionToken;
    await _launch(context: context, steps: steps, token: token);
  }

  static Future<void> _launch({
    required BuildContext context,
    required List<GuideStep> steps,
    required int token,
  }) async {
    _activeEntry?.remove();
    _activeEntry = null;

    if (!context.mounted) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final validSteps = <GuideStep>[];
    for (final step in steps) {
      if (step.targetKey.currentContext != null) {
        validSteps.add(step);
      }
    }
    if (validSteps.isEmpty || token != _sessionToken) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _GuideOverlayHost(
        steps: validSteps,
        onFinish: () {
          if (_activeEntry == entry) {
            _activeEntry?.remove();
            _activeEntry = null;
          }
        },
      ),
    );
    _activeEntry = entry;
    overlay.insert(entry);
  }
}

class _GuideOverlayHost extends StatefulWidget {
  final List<GuideStep> steps;
  final VoidCallback onFinish;

  const _GuideOverlayHost({
    required this.steps,
    required this.onFinish,
  });

  @override
  State<_GuideOverlayHost> createState() => _GuideOverlayHostState();
}

class _GuideOverlayHostState extends State<_GuideOverlayHost> {
  int _index = 0;
  Rect? _targetRect;
  bool _resolving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolveTarget());
  }

  Future<void> _resolveTarget() async {
    if (!mounted || _index >= widget.steps.length) return;
    setState(() => _resolving = true);

    final step = widget.steps[_index];
    final targetCtx = step.targetKey.currentContext;
    if (targetCtx == null) {
      _next();
      return;
    }

    try {
      await Scrollable.ensureVisible(
        targetCtx,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: 0.35,
      );
    } catch (_) {
      // Target is not inside a Scrollable (e.g., AppBar action or FAB).
    }

    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    final updatedCtx = step.targetKey.currentContext;
    final overlayObj = Overlay.maybeOf(context, rootOverlay: true)
        ?.context
        .findRenderObject();
    final targetObj = updatedCtx?.findRenderObject();

    if (targetObj is RenderBox &&
        targetObj.hasSize &&
        overlayObj is RenderBox &&
        overlayObj.hasSize) {
      final offset = targetObj.localToGlobal(Offset.zero, ancestor: overlayObj);
      final pad = step.targetPadding;
      final rawRect = offset & targetObj.size;
      final padded = Rect.fromLTRB(
        rawRect.left - pad.left,
        rawRect.top - pad.top,
        rawRect.right + pad.right,
        rawRect.bottom + pad.bottom,
      );
      setState(() {
        _targetRect = padded;
        _resolving = false;
      });
    } else {
      _next();
    }
  }

  void _next() {
    if (_index + 1 < widget.steps.length) {
      setState(() => _index++);
      WidgetsBinding.instance.addPostFrameCallback((_) => _resolveTarget());
    } else {
      widget.onFinish();
    }
  }

  void _back() {
    if (_index > 0) {
      setState(() => _index--);
      WidgetsBinding.instance.addPostFrameCallback((_) => _resolveTarget());
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screenSize = media.size;
    final safeTop = media.padding.top + 8;
    final safeBottom = media.padding.bottom + 8;
    final step = widget.steps[_index];
    final accent = step.accentColor ?? AppColors.primary;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final rect = _targetRect;
    final cardWidth = math.min(screenSize.width - 32.0, 340.0);

    bool showBelow = true;
    double cardLeft = (screenSize.width - cardWidth) / 2;
    double cardTop = safeTop;
    double arrowCenterX = screenSize.width / 2;

    if (rect != null) {
      final spaceBelow = screenSize.height - safeBottom - rect.bottom;
      final spaceAbove = rect.top - safeTop;
      showBelow = spaceBelow >= 210 || spaceBelow >= spaceAbove;

      cardLeft = (rect.center.dx - cardWidth / 2)
          .clamp(16.0, math.max(16.0, screenSize.width - cardWidth - 16.0));
      arrowCenterX = rect.center.dx
          .clamp(cardLeft + 24.0, cardLeft + cardWidth - 24.0);

      if (showBelow) {
        cardTop = (rect.bottom + 12.0)
            .clamp(safeTop, math.max(safeTop, screenSize.height - safeBottom - 200));
      }
    }

    final double? cardBottom = rect != null && !showBelow
        ? (screenSize.height - rect.top + 12.0)
            .clamp(safeBottom, math.max(safeBottom, screenSize.height - safeTop - 200))
        : null;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Dimmed backdrop with spotlight cutout
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _next,
              child: CustomPaint(
                painter: _SpotlightPainter(
                  targetRect: _resolving ? null : rect,
                  borderRadius: step.borderRadius,
                  accentColor: accent,
                ),
              ),
            ),
          ),

          if (!_resolving && rect != null) ...[
            // Pointer arrow
            Positioned(
              left: arrowCenterX - 9,
              top: showBelow ? cardTop - 9 : null,
              bottom: !showBelow ? (cardBottom! - 9) : null,
              child: CustomPaint(
                size: const Size(18, 10),
                painter: _ArrowPainter(
                  color: theme.cardColor,
                  pointingUp: showBelow,
                ),
              ),
            ),

            // Tooltip card
            Positioned(
              left: cardLeft,
              top: showBelow ? cardTop : null,
              bottom: !showBelow ? cardBottom : null,
              width: cardWidth,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Container(
                  key: ValueKey(_index),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withOpacity(0.1)
                          : accent.withOpacity(0.22),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.28),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: accent.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(step.icon, size: 18, color: accent),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              step.title,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: theme.textTheme.titleLarge?.color,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: accent.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${_index + 1}/${widget.steps.length}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        step.description,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: isDark ? Colors.white70 : Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          TextButton(
                            onPressed: widget.onFinish,
                            style: TextButton.styleFrom(
                              foregroundColor: isDark
                                  ? Colors.white54
                                  : Colors.grey.shade600,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Skip',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (_index > 0) ...[
                            TextButton(
                              onPressed: _back,
                              style: TextButton.styleFrom(
                                foregroundColor: accent,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Back',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          ElevatedButton(
                            onPressed: _next,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              _index + 1 < widget.steps.length
                                  ? 'Next'
                                  : 'Got it',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final Rect? targetRect;
  final double borderRadius;
  final Color accentColor;

  const _SpotlightPainter({
    required this.targetRect,
    required this.borderRadius,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final overlayPaint = Paint()
      ..color = Colors.black.withOpacity(0.72)
      ..style = PaintingStyle.fill;

    if (targetRect == null) {
      canvas.drawPath(fullPath, overlayPaint);
      return;
    }

    final rrect = RRect.fromRectAndRadius(
      targetRect!,
      Radius.circular(borderRadius),
    );
    final cutoutPath = Path()..addRRect(rrect);
    final combined = Path.combine(
      PathOperation.difference,
      fullPath,
      cutoutPath,
    );
    canvas.drawPath(combined, overlayPaint);

    final glowPaint = Paint()
      ..color = accentColor.withOpacity(0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0;
    canvas.drawRRect(rrect, glowPaint);

    final ringPaint = Paint()
      ..color = Colors.white.withOpacity(0.95)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRRect(rrect, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.accentColor != accentColor;
  }
}

class _ArrowPainter extends CustomPainter {
  final Color color;
  final bool pointingUp;

  const _ArrowPainter({
    required this.color,
    required this.pointingUp,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path();
    if (pointingUp) {
      path.moveTo(0, size.height);
      path.lineTo(size.width / 2, 0);
      path.lineTo(size.width, size.height);
    } else {
      path.moveTo(0, 0);
      path.lineTo(size.width / 2, size.height);
      path.lineTo(size.width, 0);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.pointingUp != pointingUp;
  }
}
