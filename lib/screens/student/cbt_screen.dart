import 'package:flutter/material.dart';

import 'development_placeholder.dart';

class CBTScreen extends StatelessWidget {
  final String studentNisn;

  const CBTScreen({super.key, this.studentNisn = '0097011284'});

  @override
  Widget build(BuildContext context) {
    return const DevelopmentPlaceholderScreen(title: 'CBT');
  }
}
