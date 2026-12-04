import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:spendly/utils/colors.dart';

class CustomButton extends StatefulWidget {
  final String text;
  final FutureOr<void> Function()? onPressed;
  final Color? backgroundColor;
  final Gradient? gradient;
  final Color? textColor;
  final Color? borderColor;
  final Color? loaderColor;
  final double fontSize;
  final double borderRadius;
  final EdgeInsets padding;
  final double elevation;
  final bool isLoading;
  final bool isOutlined;
  final Widget? icon;
  final double? width;
  final double height;
  final bool isDisabled;

  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.backgroundColor,
    this.gradient,
    this.textColor,
    this.borderColor,
    this.loaderColor,
    this.fontSize = 16,
    this.borderRadius = 14,
    this.padding = const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
    this.elevation = 2,
    this.isLoading = false,
    this.isOutlined = false,
    this.icon,
    this.width,
    this.height = 54,
    this.isDisabled = false,
  });

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton>
    with SingleTickerProviderStateMixin {
  bool _innerLoading = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _handlePress() async {
    if (widget.onPressed == null ||
        widget.isDisabled ||
        widget.isLoading ||
        _innerLoading) return;

    HapticFeedback.lightImpact();
    _animationController.forward().then((_) => _animationController.reverse());

    // Hide keyboard when button is clicked
    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _innerLoading = true;
    });

    try {
      await widget.onPressed!();
    } finally {
      if (mounted) {
        setState(() {
          _innerLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool loading = widget.isLoading || _innerLoading;
    final bool disabled =
        widget.isDisabled || widget.onPressed == null || loading;

    final effectiveBackgroundColor =
        widget.backgroundColor ?? AppColors.primary;
    final effectiveTextColor = widget.textColor ??
        (widget.isOutlined ? effectiveBackgroundColor : Colors.white);
    final effectiveLoaderColor = widget.loaderColor ?? effectiveTextColor;
    final effectiveBorderColor = widget.borderColor ?? effectiveBackgroundColor;

    return AbsorbPointer(
      absorbing: disabled,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) => Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        ),
        child: Container(
          width: widget.width ?? double.infinity,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: widget.isOutlined
                ? Border.all(
                    color: disabled
                        ? effectiveBorderColor.withValues(alpha: 0.45)
                        : effectiveBorderColor,
                    width: 1.4,
                  )
                : null,
            gradient: (!widget.isOutlined && !disabled)
                ? (widget.gradient ??
                    LinearGradient(
                      colors: [
                        effectiveBackgroundColor,
                        effectiveBackgroundColor.withValues(alpha: 0.85),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ))
                : null,
            color: widget.isOutlined
                ? Colors.transparent
                : (disabled
                    ? effectiveBackgroundColor.withValues(alpha: 0.5)
                    : (widget.gradient == null
                        ? effectiveBackgroundColor
                        : null)),
            boxShadow: (disabled || widget.isOutlined)
                ? null
                : [
                    BoxShadow(
                      color: effectiveBackgroundColor.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: disabled ? null : _handlePress,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: Padding(
                padding: widget.padding,
                child: Center(
                  child: loading
                      ? SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: effectiveLoaderColor,
                            strokeWidth: 2.4,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.icon != null) ...[
                              widget.icon!,
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                widget.text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: disabled
                                      ? effectiveTextColor.withValues(alpha: 0.6)
                                      : effectiveTextColor,
                                  fontSize: widget.fontSize,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
