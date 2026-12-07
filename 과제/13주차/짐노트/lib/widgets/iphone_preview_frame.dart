import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Wraps the app in an iPhone 17 Pro (402 x 874 pt) viewport when running
/// on desktop or web so layout proportions stay faithful during development.
class IPhone17ProFrame extends StatelessWidget {
  const IPhone17ProFrame({super.key, required this.child});

  static const Size logicalSize = Size(402, 874);
  static const EdgeInsets safeAreaPadding = EdgeInsets.only(top: 54, bottom: 20);

  final Widget child;

  bool get _isMobileDevice =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  @override
  Widget build(BuildContext context) {
    if (_isMobileDevice) {
      return child;
    }

    final mediaQuery = MediaQuery.of(context);

    return ColoredBox(
      color: const Color(0xFFE5EAE7),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FittedBox(
            fit: BoxFit.contain,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1C201E),
                borderRadius: BorderRadius.circular(50),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x28000000),
                    blurRadius: 28,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(6),
              child: SizedBox(
                width: logicalSize.width,
                height: logicalSize.height,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(44),
                  child: Stack(
                    children: [
                      MediaQuery(
                        data: mediaQuery.copyWith(
                          size: logicalSize,
                          padding: safeAreaPadding,
                          viewPadding: safeAreaPadding,
                          devicePixelRatio: 3.0,
                        ),
                        child: child,
                      ),
                      const IgnorePointer(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: _DynamicIsland(),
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

class _DynamicIsland extends StatelessWidget {
  const _DynamicIsland();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      height: 32,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }
}
