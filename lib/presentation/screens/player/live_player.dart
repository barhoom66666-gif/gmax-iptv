part of '../screens.dart';

class LivePlayerPage extends StatefulWidget {
  final VideoModel videoModel;

  const LivePlayerPage({
    super.key,
    required this.videoModel,
  });

  @override
  State<LivePlayerPage> createState() => _LivePlayerPageState();
}

class _LivePlayerPageState extends State<LivePlayerPage> {
  late VideoModel videoModel;
  late VideoController _controller;
  Player player = Player();

  @override
  void initState() {
    super.initState();
    goFullScreen(true);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    videoModel = widget.videoModel;
    _controller = VideoController(player);
    player.open(kIsDebugTest ? Media(kVideoBunny) : Media(videoModel.url));
  }

  @override
  void dispose() {
    player.stop();
    player.dispose();
    goFullScreen(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlzaabiPlayerView(
      player: player,
      controller: _controller,
      title: videoModel.title,
      isLive: true,
      onClose: () => context.pop(),
    );
  }
}
