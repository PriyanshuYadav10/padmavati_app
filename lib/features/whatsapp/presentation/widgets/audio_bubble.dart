import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Inline voice-message player: play/pause + a seek bar + duration, all in-app.
class AudioBubble extends StatefulWidget {
  const AudioBubble({super.key, required this.url});
  final String url;

  @override
  State<AudioBubble> createState() => _AudioBubbleState();
}

class _AudioBubbleState extends State<AudioBubble> {
  final _player = AudioPlayer();
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _playing = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _player.onDurationChanged.listen((d) {
      if (mounted && d > Duration.zero) setState(() => _duration = d);
    });
    _player.onPositionChanged.listen((p) {
      if (!mounted) return;
      setState(() {
        _position = p;
        // Playback has actually started — drop the loading spinner.
        if (_loading && p > Duration.zero) _loading = false;
      });
    });
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() {
        _playing = false;
        _position = Duration.zero;
      });
    });
    _player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() {
        _playing = s == PlayerState.playing;
        if (s == PlayerState.playing) _loading = false;
      });
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    try {
      if (_playing) {
        await _player.pause();
        return;
      }
      setState(() => _loading = true);
      // Resume mid-clip instead of restarting from the beginning.
      if (_position > Duration.zero) {
        await _player.resume();
      } else {
        await _player.play(UrlSource(widget.url));
      }
      // Remote clips often don't push their length via onDurationChanged, which
      // would leave the seek bar stuck at 0 — pull it directly as a fallback.
      final d = await _player.getDuration();
      if (mounted && d != null && d > Duration.zero) {
        setState(() => _duration = d);
      }
    } catch (_) {
      // ignore playback errors
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final max = _duration.inMilliseconds.toDouble();
    final value = _position.inMilliseconds.clamp(0, _duration.inMilliseconds).toDouble();
    return SizedBox(
      width: 220,
      child: Row(
        children: [
          GestureDetector(
            onTap: _toggle,
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(color: AppColors.whatsapp, shape: BoxShape.circle),
              child: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(11),
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 2.5,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                    activeTrackColor: AppColors.whatsapp,
                    thumbColor: AppColors.whatsapp,
                  ),
                  child: Slider(
                    value: max > 0 ? value : 0,
                    max: max > 0 ? max : 1,
                    onChanged: max > 0
                        ? (v) => _player.seek(Duration(milliseconds: v.toInt()))
                        : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    _duration == Duration.zero ? 'Voice message' : _fmt(_position),
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
