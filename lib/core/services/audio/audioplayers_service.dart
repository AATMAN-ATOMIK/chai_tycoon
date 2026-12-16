import 'package:audioplayers/audioplayers.dart';

import 'audio_service.dart';

/// Stubbed [AudioService] backed by `audioplayers`.
final class AudioplayersService implements AudioService {
  AudioplayersService({AudioPlayer? player})
      : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<void> playTap() async {
    // Asset playback wired when sound assets are added.
  }

  @override
  Future<void> playUpgrade() async {}

  @override
  Future<void> playCoin() async {}

  @override
  Future<void> dispose() => _player.dispose();
}
