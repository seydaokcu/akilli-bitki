import 'package:flutter/widgets.dart';

/// 390 genişlikli tasarımı ekran genişliğine ölçekleyen FittedBox.
/// Düz FittedBox gevşek kısıtta (ör. Scaffold gövdesi, kaydırma alanı) çocuğu 390 genişlikte
/// bırakır; 390'dan geniş ekranlarda içerik sola yaslı kalıp sağda boşluk oluşur. Bu sarmalayıcı
/// genişliği her zaman eldeki alanın tamamına sabitler.
class GenisFit extends StatelessWidget {
  const GenisFit({super.key, this.fit = BoxFit.fitWidth, this.alignment = Alignment.center, required this.child});
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: double.infinity, child: FittedBox(fit: fit, alignment: alignment, child: child));
}
