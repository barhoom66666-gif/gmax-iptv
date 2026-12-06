part of '../screens.dart';

/// Custom full-screen player used for movies, series episodes and live TV.
///
/// The default media_kit controls are replaced with a simple overlay:
/// a seek bar, play/pause, -10s / +10s and a mute button.
class AlzaabiPlayerView extends StatefulWidget {
  const AlzaabiPlayerView({
    super.key,
    required this.player,
    required this.controller,
    required this.title,
    this.isLive = false,
    this.showTopBar = true,
    this.onClose,
    this.aspectRatio,
    this.topBarAction,
  });

  final Player player;
  final VideoController controller;
  final String title;
  final bool isLive;
  final bool showTopBar;
  final VoidCallback? onClose;
  final double? aspectRatio;
  final Widget? topBarAction;

  @override
  State<AlzaabiPlayerView> createState() => _AlzaabiPlayerViewState();
}

class _AlzaabiPlayerViewState extends State<AlzaabiPlayerView> {
  final List<StreamSubscription> _subscriptions = [];
  Timer? _hideTimer;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _playing = false;
  bool _buffering = false;
  double _volume = 100.0;
  bool _isMuted = false;
  double _lastVolume = 100.0;
  bool _controlsVisible = true;
  bool _dragging = false;
  double _dragValue = 0;

  bool get _muted => _isMuted;

  @override
  void initState() {
    super.initState();
    _playing = widget.player.state.playing;
    _position = widget.player.state.position;
    _duration = widget.player.state.duration;
    _volume = widget.player.state.volume;
    _isMuted = _volume <= 1.0;
    _lastVolume = _volume > 1.0 ? _volume : 100.0;

    _subscriptions.add(widget.player.stream.playing.listen((value) {
      if (!mounted) return;
      setState(() => _playing = value);
      _scheduleHide();
    }));
    _subscriptions.add(widget.player.stream.position.listen((value) {
      if (!mounted || _dragging) return;
      setState(() => _position = value);
    }));
    _subscriptions.add(widget.player.stream.duration.listen((value) {
      if (!mounted) return;
      setState(() => _duration = value);
    }));
    _subscriptions.add(widget.player.stream.buffering.listen((value) {
      if (!mounted) return;
      setState(() => _buffering = value);
    }));
    _scheduleHide();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    super.dispose();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (!_playing) return;
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _controlsVisible = false);
    });
  }

  void _showControls() {
    setState(() => _controlsVisible = true);
    _scheduleHide();
  }

  void _toggleControls() {
    if (_controlsVisible) {
      _hideTimer?.cancel();
      setState(() => _controlsVisible = false);
    } else {
      _showControls();
    }
  }

  void _togglePlay() {
    widget.player.playOrPause();
    _showControls();
  }

  void _skip(int seconds) {
    if (widget.isLive) return;
    final target = _position + Duration(seconds: seconds);
    final max = _duration;
    var value = target;
    if (value < Duration.zero) value = Duration.zero;
    if (max > Duration.zero && value > max) value = max;
    widget.player.seek(value);
    setState(() => _position = value);
    _showControls();
  }

  void _toggleMute() {
    if (_muted) {
      final target = _lastVolume.clamp(1.0, 100.0).toDouble();
      widget.player.setVolume(target);
      setState(() {
        _isMuted = false;
        _volume = target;
      });
    } else {
      _lastVolume = _volume > 1.0 ? _volume : 100.0;
      widget.player.setVolume(0.0);
      setState(() {
        _isMuted = true;
        _volume = 0.0;
      });
    }
    _showControls();
  }

  void _seekToFraction(double fraction) {
    final maxMs = _duration.inMilliseconds;
    if (maxMs <= 0) return;
    final ms = (fraction.clamp(0.0, 1.0) * maxMs).round();
    widget.player.seek(Duration(milliseconds: ms));
    setState(() => _position = Duration(milliseconds: ms));
  }

  String _format(Duration value) {
    final hours = value.inHours;
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          /// Video (tap to show/hide controls)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleControls,
            child: video.Video(
              controller: widget.controller,
              wakelock: true,
              controls: NoVideoControls,
              fit: BoxFit.contain,
              aspectRatio: widget.aspectRatio,
            ),
          ),

          if (_buffering)
            const Center(
              child: ProgressRing(
                strokeWidth: 3,
                activeColor: Color(0xFFD5B055),
              ),
            ),

          if (_controlsVisible) ...[
            // Dark gradient for readability
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.65),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withOpacity(0.82),
                      ],
                      stops: const [0.0, 0.25, 0.55, 1.0],
                    ),
                  ),
                ),
              ),
            ),

            if (widget.showTopBar)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Directionality(
                    textDirection: AppLanguage.direction,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Row(
                        children: [
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: widget.onClose ?? () => context.pop(),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.35),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0x66D5B055),
                                ),
                              ),
                              child: const Icon(
                                FluentIcons.chrome_close,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: styleTitle.copyWith(
                                fontSize: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          if (widget.topBarAction != null)
                            widget.topBarAction!,
                          if (widget.isLive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD5B055),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF8B1A1A),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    tr("مباشر"),
                                    style: styleBody.copyWith(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF20170A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!widget.isLive) _buildSeekBar(),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            _controlButton(
                              icon: _playing
                                  ? FluentIcons.pause
                                  : FluentIcons.play,
                              size: 30,
                              onTap: _togglePlay,
                            ),
                            if (!widget.isLive) ...[
                              const SizedBox(width: 8),
                              _skipButton(seconds: -10),
                              const SizedBox(width: 8),
                              _skipButton(seconds: 10),
                            ],
                            const SizedBox(width: 10),
                            _controlButton(
                              icon: _muted
                                  ? FluentIcons.volume0
                                  : FluentIcons.volume3,
                              size: 24,
                              onTap: _toggleMute,
                            ),
                            const Spacer(),
                            if (!widget.isLive)
                              Text(
                                '${_format(_position)} / ${_format(_duration)}',
                                style: styleBody.copyWith(
                                  fontSize: 12,
                                  color: const Color(0xB3FFFFFF),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSeekBar() {
    final maxMs = _duration.inMilliseconds;
    final max = maxMs > 0 ? maxMs.toDouble() : 1.0;
    final double value = (_dragging
            ? _dragValue
            : _position.inMilliseconds.toDouble())
        .clamp(0.0, max)
        .toDouble();

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final progressWidth = width * (value / max);

        void updateFromDx(double dx) {
          if (maxMs <= 0) return;
          final double fraction =
              (dx / width).clamp(0.0, 1.0).toDouble();
          setState(() {
            _dragging = true;
            _dragValue = fraction * max;
          });
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            updateFromDx(details.localPosition.dx);
            _seekToFraction(details.localPosition.dx / width);
            setState(() => _dragging = false);
            _showControls();
          },
          onHorizontalDragStart: (details) =>
              updateFromDx(details.localPosition.dx),
          onHorizontalDragUpdate: (details) =>
              updateFromDx(details.localPosition.dx),
          onHorizontalDragEnd: (_) {
            if (maxMs > 0) {
              widget.player
                  .seek(Duration(milliseconds: _dragValue.round()));
              setState(() => _position = Duration(milliseconds: _dragValue.round()));
            }
            setState(() => _dragging = false);
            _showControls();
          },
          child: SizedBox(
            height: 28,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Container(
                  height: 5,
                  width: progressWidth,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE5C158), Color(0xFF9A711C)],
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Positioned(
                  left: (progressWidth - 8)
                      .clamp(0.0, width - 16)
                      .toDouble(),
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5C158),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(color: const Color(0x8A000000), blurRadius: 4),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _controlButton({
    required IconData icon,
    required VoidCallback onTap,
    double size = 26,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: size, color: Colors.white),
      ),
    );
  }

  Widget _skipButton({required int seconds}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _skip(seconds),
      child: SizedBox(
        width: 38,
        height: 38,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              seconds < 0
                  ? FontAwesomeIcons.rotateLeft
                  : FontAwesomeIcons.rotateRight,
              size: 31,
              color: Colors.white,
            ),
            Text(
              '10',
              style: styleBody.copyWith(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
