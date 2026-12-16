import 'package:flutter/material.dart';

import 'development_placeholder.dart';

class WawancaraScreen extends StatelessWidget {
  final String studentNisn;

  const WawancaraScreen({super.key, this.studentNisn = '0097011284'});

  @override
  Widget build(BuildContext context) {
    return const DevelopmentPlaceholderScreen(title: 'Wawancara');
  }
}
