import 'package:flutter/material.dart';

import 'member_home_style.dart';

class AuthBrandPanel extends StatelessWidget {
  const AuthBrandPanel({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: HomeStyle.navy,
    child: LayoutBuilder(
      builder: (context, box) {
        final showPhoto = box.maxHeight >= 450;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ColoredBox(
              color: HomeStyle.card,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: CampusBrand(),
                ),
              ),
            ),
            if (showPhoto)
              Expanded(
                flex: 3,
                child: Image.asset(
                  HomeStyle.photo,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -.35),
                  excludeFromSemantics: true,
                ),
              ),
            Expanded(
              flex: 2,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your campus.\nYour people.',
                      style: HomeStyle.heading(42, color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Connect with students, learn from alumni and build something together.',
                      style: TextStyle(color: Colors.white, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
