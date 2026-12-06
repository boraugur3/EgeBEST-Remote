import 'package:flutter/material.dart';

class EgebestBrand extends StatelessWidget {
  const EgebestBrand({super.key});
  Widget _crop(double x, double y, double width, double height) => SizedBox(
        width: width,
        height: height,
        child: ClipRect(
            child: Stack(children: [
          Positioned(
              left: -x,
              top: -y,
              child: Image.asset('assets/egebest-original.png',
                  width: 237, height: 89, fit: BoxFit.fill))
        ])),
      );
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        _crop(15, 17, 43, 46),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text.rich(
              TextSpan(children: [
                TextSpan(
                    text: 'Ege', style: TextStyle(color: Color(0xFF23262D))),
                TextSpan(
                    text: 'BEST', style: TextStyle(color: Color(0xFFC71935))),
              ]),
              style: TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 26,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8)),
          const SizedBox(height: 3),
          const Text('REMOTE',
              style: TextStyle(
                  color: Color(0xFF475569),
                  fontSize: 12,
                  letterSpacing: 4,
                  fontWeight: FontWeight.w600)),
        ]),
      ]);
}
