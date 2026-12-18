import 'package:flutter/material.dart';

/// Pop-up compacto de volume (estilo player de vídeo).
/// Gerencia seu próprio estado interno e avisa o pai via [onChanged].
class PlayerVolumeDialog extends StatefulWidget {
  final double initialVolume;
  final ValueChanged<double> onChanged;

  const PlayerVolumeDialog({
    super.key,
    required this.initialVolume,
    required this.onChanged,
  });

  @override
  State<PlayerVolumeDialog> createState() => _PlayerVolumeDialogState();
}

class _PlayerVolumeDialogState extends State<PlayerVolumeDialog> {
  late double _volume;

  @override
  void initState() {
    super.initState();
    _volume = widget.initialVolume;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        width: 250,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF211A15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2A211C), width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.volume_up, color: Colors.white, size: 32),
            const SizedBox(height: 10),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: const Color(0xFFFF6D1A),
                thumbColor: const Color(0xFFFF8A00),
                overlayColor: const Color(0xFFFF8A00).withValues(alpha: 0.2),
              ),
              child: Focus(
                autofocus: true,
                child: Slider(
                  value: _volume,
                  min: 0.0,
                  max: 1.0,
                  onChanged: (val) {
                    setState(() => _volume = val);
                    widget.onChanged(val);
                  },
                ),
              ),
            ),
            Text(
              '${(_volume * 100).toInt()}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
