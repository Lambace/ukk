import 'package:flutter/material.dart';

import 'development_placeholder.dart';

class SelfAssessScreen extends StatelessWidget {
  final String studentNisn;

  const SelfAssessScreen({super.key, this.studentNisn = '0097011284'});

  @override
  Widget build(BuildContext context) {
    return const DevelopmentPlaceholderScreen(title: 'Self Assessment');
  }
}
