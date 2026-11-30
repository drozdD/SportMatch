import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../constants/app_constants.dart';

/// Icon of a predefined sport (`assets/sports/ID.svg`); custom (free-text) sports get a generic one.
class SportIcon extends StatelessWidget {
  final String sport; // id or custom text
  final double size;
  final Color? color;
  const SportIcon(this.sport, {super.key, this.size = 24, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    if (!AppConstants.sports.containsKey(sport)) return Icon(Icons.emoji_events, size: size, color: c);
    return SvgPicture.asset(
      'assets/sports/$sport.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
      semanticsLabel: AppConstants.sportLabel(sport),
    );
  }
}

/// Round map marker with the sport icon, for events on the home map: `BitmapDescriptor.bytes(await sportMarkerBytes(...))`.
/// Not wired up yet (the map has no events).
Future<Uint8List> sportMarkerBytes(String sport, {required Color background, required Color foreground, double size = 96}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawCircle(Offset(size / 2, size / 2), size / 2, Paint()..color = background);
  final id = AppConstants.sports.containsKey(sport) ? sport : null;
  if (id != null) {
    final info = await vg.loadPicture(SvgAssetLoader('assets/sports/$id.svg'), null);
    final inner = size * 0.58;
    canvas.save();
    canvas.translate((size - inner) / 2, (size - inner) / 2);
    canvas.scale(inner / info.size.width, inner / info.size.height);
    canvas.saveLayer(Offset.zero & info.size, Paint()..colorFilter = ColorFilter.mode(foreground, BlendMode.srcIn));
    canvas.drawPicture(info.picture);
    canvas.restore();
    canvas.restore();
  }
  final img = await recorder.endRecording().toImage(size.toInt(), size.toInt());
  return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}
