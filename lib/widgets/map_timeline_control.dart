import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../services/precipitation_service.dart';

class MapTimelineControl extends StatelessWidget {
  final List<PrecipitationFrame> frames;
  final int index;
  final bool isPlaying;
  final ValueChanged<int> onChanged;
  final VoidCallback onPlayPause;

  const MapTimelineControl({
    super.key,
    required this.frames,
    required this.index,
    required this.isPlaying,
    required this.onChanged,
    required this.onPlayPause,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    String time(int i) => DateFormat.Hm(t.localeName).format(
      DateTime.fromMillisecondsSinceEpoch(
        frames[i].timestamp * 1000,
        isUtc: true,
      ),
    );
    final date = DateTime.fromMillisecondsSinceEpoch(
      frames[index].timestamp * 1000,
      isUtc: true,
    );
    return Material(
      color: const Color(0xf51c2731),
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (frames.length > 1)
                  IconButton(
                    tooltip: isPlaying ? t.pauseRadar : t.playRadar,
                    onPressed: onPlayPause,
                    icon: Icon(
                      isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.white,
                    ),
                  ),
                Expanded(
                  child: Text(
                    '${t.radar} · ${DateFormat.MMMEd(t.localeName).format(date)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '${time(index)} UTC',
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
            if (frames.length > 1) ...[
              Slider(
                value: index.toDouble(),
                max: frames.length - 1.0,
                divisions: frames.length - 1,
                activeColor: Colors.white,
                inactiveColor: Colors.white38,
                semanticFormatterCallback: (v) => time(v.round()),
                onChanged: (v) => onChanged(v.round()),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final i in [0, frames.length - 1])
                    Text(
                      time(i),
                      style: const TextStyle(color: Colors.white70),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
