import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Fluid slide + fade + subtle scale page transition with outgoing parallax.
class SmoothPageTransition extends CustomTransition {
  SmoothPageTransition();

  @override
  Widget buildTransition(
    BuildContext context,
    Curve? curve,
    Alignment? alignment,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final incomingCurve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutQuart,
      reverseCurve: Curves.easeInCubic,
    );

    final outgoingCurve = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0.05, 0.0),
        end: Offset.zero,
      ).animate(incomingCurve),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.0, end: 1.0).animate(incomingCurve),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1.0).animate(incomingCurve),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.02, 0.0),
            ).animate(outgoingCurve),
            child: child,
          ),
        ),
      ),
    );
  }
}
