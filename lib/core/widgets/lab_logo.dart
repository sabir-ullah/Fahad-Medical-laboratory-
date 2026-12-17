import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../constants/app_info.dart';

class LabLogo extends StatelessWidget {
  const LabLogo({super.key, this.height = 108, this.fit = BoxFit.contain});

  final double height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/branding/logo.svg',
      height: height,
      fit: fit,
      semanticsLabel: AppInfo.name,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          'assets/branding/logo.png',
          height: height,
          fit: fit,
          semanticLabel: AppInfo.name,
        );
      },
    );
  }
}
