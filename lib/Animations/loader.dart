// import 'package:flutter/material.dart';

// /// Animated heart pulse loader shown between navigation transitions.
// class HeartLoader extends StatefulWidget {
//   const HeartLoader({super.key});
//   @override
//   State<HeartLoader> createState() => _HeartLoaderState();
// }

// class _HeartLoaderState extends State<HeartLoader>
//     with SingleTickerProviderStateMixin {
//   late final AnimationController _ctrl;
//   late final Animation<double> _scale;

//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 700),
//     )..repeat(reverse: true);
//     _scale = Tween<double>(
//       begin: 0.85,
//       end: 1.15,
//     ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
//   }

//   @override
//   void dispose() {
//     _ctrl.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Center(
//       child: AnimatedBuilder(
//         animation: _scale,
//         builder: (_, __) => Transform.scale(
//           scale: _scale.value,
//           child: Container(
//             width: 90,
//             height: 90,
//             decoration: BoxDecoration(
//               color: Colors.white,
//               shape: BoxShape.circle,
//               boxShadow: [
//                 BoxShadow(
//                   color: const Color(0xFF4E90E8).withValues(alpha: 0.4),
//                   blurRadius: 24,
//                   spreadRadius: 4,
//                 ),
//               ],
//             ),
//             child: CustomPaint(painter: _HeartPainter()),
//           ),
//         ),
//       ),
//     );
//   }
// }

// class _HeartPainter extends CustomPainter {
//   @override
//   void paint(Canvas canvas, Size size) {
//     final paint = Paint()
//       ..color = const Color(0xFFE84E3A)
//       ..style = PaintingStyle.fill;

//     final cx = size.width / 2;
//     final cy = size.height / 2;
//     final s = size.width * 0.28;

//     final path = Path();
//     path.moveTo(cx, cy + s * 0.9);
//     path.cubicTo(cx - s * 2, cy, cx - s * 2, cy - s * 1.2, cx, cy - s * 0.4);
//     path.cubicTo(cx + s * 2, cy - s * 1.2, cx + s * 2, cy, cx, cy + s * 0.9);
//     path.close();
//     canvas.drawPath(path, paint);

//     // ECG line
//     final linePaint = Paint()
//       ..color = Colors.white
//       ..strokeWidth = 2.2
//       ..strokeCap = StrokeCap.round
//       ..style = PaintingStyle.stroke;

//     final lp = Path();
//     final y = cy + s * 0.15;
//     lp.moveTo(cx - s * 1.4, y);
//     lp.lineTo(cx - s * 0.6, y);
//     lp.lineTo(cx - s * 0.2, y - s * 0.7);
//     lp.lineTo(cx + s * 0.2, y + s * 0.5);
//     lp.lineTo(cx + s * 0.5, y - s * 0.3);
//     lp.lineTo(cx + s * 0.8, y);
//     lp.lineTo(cx + s * 1.4, y);
//     canvas.drawPath(lp, linePaint);
//   }

//   @override
//   bool shouldRepaint(covariant CustomPainter old) => false;
// }

import 'package:flutter/material.dart';

class HeartLoader extends StatefulWidget {
  const HeartLoader({super.key});

  @override
  State<HeartLoader> createState() => _HeartLoaderState();
}

class _HeartLoaderState extends State<HeartLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _animation = Tween<double>(begin: -150, end: 220).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 300,
        height: 200,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(blurRadius: 10, color: Colors.black12)],
        ),

        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            return Stack(
              children: [
                Positioned(
                  left: _animation.value,
                  bottom: 20,
                  child: Transform.translate(
                    offset: Offset(
                      0,
                      10 * (1 - (_controller.value - 0.5).abs() * 2),
                    ),
                    child: Image.asset('assets/images/heart.png', width: 140),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
