// Seçenek 1 · Bitki ekle (Figma 109:74) ve Bitki eklendi (109:122).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'ak_kit.dart';

class AddPlantView extends StatelessWidget {
  const AddPlantView({
    super.key,
    required this.name,
    required this.latin,
    required this.location,
    required this.iotEnabled,
    required this.interval,
    required this.time,
    required this.loading,
    this.photo,
    this.file,
    this.fromRecognition = false,
    this.sensor1Busy,
    this.sensor2Busy,
    this.selectedSensor,
    this.onBack,
    this.onPhoto,
    this.onLocation,
    this.onToggleIot,
    this.onSelectSensor,
    this.onInterval,
    this.onTime,
    this.onSubmit,
  });

  final TextEditingController name, latin;
  final String location, time;
  final bool iotEnabled, loading, fromRecognition;
  final int interval;
  final String? photo, sensor1Busy, sensor2Busy;
  final File? file;
  final int? selectedSensor;
  final VoidCallback? onBack, onPhoto, onToggleIot, onTime, onSubmit;
  final ValueChanged<String>? onLocation;
  final ValueChanged<int>? onSelectSensor, onInterval;

  static const _cam = '<svg width="20" height="20" viewBox="0 0 20 20" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M3.3335 6.66666C3.3335 5.74999 4.0835 4.99999 5.00016 4.99999H6.66683L7.91683 3.33333H12.0835L13.3335 4.99999H15.0002C15.9168 4.99999 16.6668 5.74999 16.6668 6.66666V14.1667C16.6668 15.0833 15.9168 15.8333 15.0002 15.8333H5.00016C4.0835 15.8333 3.3335 15.0833 3.3335 14.1667V6.66666Z" stroke="white" stroke-width="1.41667"/><path d="M10.0002 13.3333C11.611 13.3333 12.9168 12.0275 12.9168 10.4167C12.9168 8.80584 11.611 7.5 10.0002 7.5C8.38933 7.5 7.0835 8.80584 7.0835 10.4167C7.0835 12.0275 8.38933 13.3333 10.0002 13.3333Z" stroke="white" stroke-width="1.41667"/></svg>';
  static const _minus = '<svg width="28" height="28" viewBox="0 0 28 28" fill="none" xmlns="http://www.w3.org/2000/svg"><rect width="28" height="28" rx="14" fill="white"/><path d="M10.036 16.784V15.184H17.236V16.784H10.036Z" fill="#1E3B30"/></svg>';
  static const _plus = '<svg width="28" height="28" viewBox="0 0 28 28" fill="none" xmlns="http://www.w3.org/2000/svg"><rect width="28" height="28" rx="14" fill="white"/><path d="M12.852 20V16.784H9.636V15.184H12.852V12H14.452V15.184H17.636V16.784H14.452V20H12.852Z" fill="#1E3B30"/></svg>';

  @override
  Widget build(BuildContext context) {
    final planY = iotEnabled ? 772.0 : 676.0;
    final height = planY + 88 + 140;
    return AkScreen(
      height: height,
      background: vgrad([(0, AkC.mintTop), (0.20 * 1110 / height, AkC.mintMid), (0.25 * 1110 / height, Colors.white), (1, Colors.white)]),
      bottom: Stack(children: [P(16, 6, AkPill('Bitkiyi kaydet', width: 358, loading: loading, onTap: onSubmit))]),
      bottomHeight: 96,
      children: [
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(0, 58, IgnorePointer(child: SizedBox(width: kW, child: t('Yeni bitki', 16, w6, AkC.ink, align: TextAlign.center)))),
        P(110, 110, GestureDetector(
          onTap: onPhoto,
          child: Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [sh(0.10, 20, 8)]),
            clipBehavior: Clip.antiAlias,
            child: file != null
                ? plantImg(null, file: file, fit: BoxFit.cover)
                : photo != null
                    ? Padding(padding: const EdgeInsets.fromLTRB(15, 14, 15, 6), child: plantImg(photo))
                    : Center(child: t('Fotoğraf\nekle', 14, w6, AkC.muted, align: TextAlign.center)),
          ),
        )),
        P(244, 232, GestureDetector(
          onTap: onPhoto,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: AkC.orange, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
            alignment: Alignment.center,
            child: svgS(_cam),
          ),
        )),
        P(16, 302, AkField(label: 'Bitki adı', controller: name, hint: 'Örn. Deve Tabanı', tag: fromRecognition ? 'Tanımadan geldi' : null)),
        P(16, 398, AkField(label: 'Latince ad', controller: latin, hint: 'İsteğe bağlı', italic: true)),
        P(16, 494, t('Konum', 13, w5, AkC.ink)),
        P(16, 518, _seg(['Ev', 'Balkon', 'Bahçe'], ['Ev', 'Balkon', 'Bahçe'].indexOf(location), (i) => onLocation?.call(['Ev', 'Balkon', 'Bahçe'][i]))),
        P(16, 590, GestureDetector(
          onTap: onToggleIot,
          child: Container(
            width: 358,
            height: 72,
            decoration: BoxDecoration(color: const Color(0xFFE8F9FC), borderRadius: BorderRadius.circular(20)),
            child: Stack(children: [
              P(18, 14, t('IoT sensörünü etkinleştir', 15, w6, AkC.ink)),
              P(18, 38, t('Nem otomatik ölçülsün, gerekince sulansın', 12, w4, const Color(0xFF1F6E8C))),
              P(294, 22, akToggle(iotEnabled, onToggleIot)),
            ]),
          ),
        )),
        if (iotEnabled) ...[
          P(16, 676, t('Sensör', 13, w5, AkC.ink)),
          P(16, 700, _seg(
            [sensor1Busy != null ? 'Sensör 1 · dolu' : 'Sensör 1', sensor2Busy != null ? 'Sensör 2 · dolu' : 'Sensör 2'],
            selectedSensor == null ? -1 : selectedSensor! - 1,
            (i) {
              if ((i == 0 ? sensor1Busy : sensor2Busy) == null) onSelectSensor?.call(i + 1);
            },
          )),
        ],
        P(16, planY, t('Sulama planı', 13, w5, AkC.ink)),
        P(16, planY + 24, Container(
          width: 358,
          height: 64,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AkC.line)),
          child: Stack(children: [
            P(18, 22, t('Kaç günde bir', 13, w5, AkC.body)),
            P(124, 12, Container(
              width: 118,
              height: 40,
              decoration: BoxDecoration(color: const Color(0xFFF1F5F2), borderRadius: BorderRadius.circular(20)),
              child: Stack(children: [
                P(6, 6, GestureDetector(onTap: () => onInterval?.call(-1), child: svgS(_minus))),
                P(84, 6, GestureDetector(onTap: () => onInterval?.call(1), child: svgS(_plus))),
                P(34, 11, SizedBox(width: 50, child: t('$interval gün', 13, w6, AkC.ink, align: TextAlign.center))),
              ]),
            )),
            P(277, 12, GestureDetector(
              onTap: onTime,
              child: Container(
                width: 65,
                height: 36,
                decoration: BoxDecoration(color: const Color(0xFFF1F5F2), borderRadius: BorderRadius.circular(20)),
                alignment: Alignment.center,
                child: t(time, 13, w6, AkC.ink),
              ),
            )),
          ]),
        )),
      ],
    );
  }

  /// Gri hap içinde turuncu seçili parça (Konum / Sensör seçicileri).
  Widget _seg(List<String> items, int sel, ValueChanged<int> onTap) {
    final w = 350 / items.length;
    return Container(
      width: 358,
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: const Color(0xFFF1F5F2), borderRadius: BorderRadius.circular(26)),
      child: Row(children: [
        for (var i = 0; i < items.length; i++)
          GestureDetector(
            onTap: () => onTap(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: w,
              height: 44,
              decoration: BoxDecoration(color: i == sel ? AkC.orange : Colors.transparent, borderRadius: BorderRadius.circular(22), boxShadow: i == sel ? [shOrange(0.20, 10, 4)] : null),
              alignment: Alignment.center,
              child: t(items[i], 14, w6, i == sel ? Colors.white : AkC.body),
            ),
          ),
      ]),
    );
  }
}

class PlantAddedView extends StatelessWidget {
  const PlantAddedView({super.key, required this.title, required this.body, this.photo, this.file, this.onOpen, this.onAddAnother});
  final String title, body;
  final String? photo;
  final File? file;
  final VoidCallback? onOpen, onAddAnother;

  static const _konf = [(70.0, 150.0, 20.0, Color(0xFF8FD06F)), (300.0, 130.0, -30.0, AkC.orange), (330.0, 240.0, 40.0, Color(0xFF7CC36A)), (40.0, 260.0, -50.0, Color(0xFFF6C445)), (200.0, 120.0, 10.0, AkC.green), (120.0, 110.0, 60.0, Color(0xFFF2783A))];

  @override
  Widget build(BuildContext context) {
    return AkScreen(
      height: 844,
      background: vgrad([(0, AkC.mintTop), (0.6, const Color(0xFFF0FAF4)), (1, Colors.white)]),
      children: [
        P(45, 120, ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(width: 300, height: 300, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.6), shape: BoxShape.circle)),
        )),
        P(0, 300, IgnorePointer(child: ill('cicek_seridi', w: kW, h: 130))),
        if (file != null)
          P(195, 215, ClipOval(child: SizedBox(width: 140, height: 140, child: plantImg(null, file: file, fit: BoxFit.cover))))
        else
          P(190, 200, SizedBox(width: 150, height: 170, child: plantImg(photo))),
        P(50, 263, ill('filiz_duz', w: 152, h: 167)),
        for (final k in _konf)
          P(k.$1, k.$2, Transform.rotate(
            angle: -k.$3 * math.pi / 180,
            alignment: Alignment.topLeft,
            child: Container(width: 14, height: 8, decoration: BoxDecoration(color: k.$4, borderRadius: const BorderRadius.all(Radius.elliptical(7, 4)))),
          )),
        P(0, 410, IgnorePointer(child: Container(width: kW, height: 40, decoration: BoxDecoration(gradient: vgrad([(0, const Color(0x00F0FAF4)), (1, const Color(0xFFF2FBF5))]))))),
        P(167, 462, Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(color: AkC.green, shape: BoxShape.circle, boxShadow: [BoxShadow(color: AkC.green.withValues(alpha: 0.20), blurRadius: 16, offset: const Offset(0, 6))]),
          alignment: Alignment.center,
          child: svgS(AkI.checkBig),
        )),
        P(16, 538, SizedBox(width: 358, child: t(title, 26, w7, AkC.ink, align: TextAlign.center, maxLines: 1))),
        P(40, 578, SizedBox(width: 310, child: t(body, 15, w4, AkC.body, align: TextAlign.center, height: 22))),
        P(16, 688, AkPill('Bitkiye git', width: 358, onTap: onOpen)),
        P(16, 756, AkPill('Başka bitki ekle', width: 358, primary: false, outlined: true, onTap: onAddAnother)),
      ],
    );
  }
}
