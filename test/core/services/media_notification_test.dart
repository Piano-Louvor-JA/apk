import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:louvorja_piano_mobile/core/services/media_notification.dart';
import 'package:louvorja_piano_mobile/core/services/media_session.dart';

class _Source extends MediaSource {
  _Source(this.title, {this.remote = false});

  final String title;
  final bool remote;
  bool open = false;
  bool playing = false;
  Duration position = Duration.zero;
  final actions = <String>[];
  void Function()? _changed;

  void emit({bool? open, bool? playing, Duration? position}) {
    this.open = open ?? this.open;
    this.playing = playing ?? this.playing;
    this.position = position ?? this.position;
    _changed?.call();
  }

  @override
  MediaInfo? get info => !open
      ? null
      : MediaInfo(
          title: title,
          origin: 'teste',
          playing: playing,
          position: position,
          duration: const Duration(minutes: 3),
          remote: remote,
        );

  @override
  void attach(void Function() onChange) => _changed = onChange;
  @override
  void detach() => _changed = null;
  @override
  void play() => actions.add('play');
  @override
  void pause() => actions.add('pause');
  @override
  void stop() => actions.add('stop');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.louvorja/media');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late _Source hymn;
  late _Source fundo;
  late _Source remote;
  late MediaNotification notification;
  late DateTime now;
  late List<MethodCall> calls;

  Iterable<Map<Object?, Object?>> sent(String method) => calls
      .where((c) => c.method == method)
      .map((c) => c.arguments as Map<Object?, Object?>);

  setUp(() async {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    now = DateTime(2027);
    hymn = _Source('hino');
    fundo = _Source('fundo');
    remote = _Source('computador', remote: true);
    notification = MediaNotification(now: () => now)
      ..start([hymn, fundo, remote]);
    await pumpEventQueue();
  });

  tearDown(() {
    notification.stop();
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('mídia aberta sem nunca ter tocado não aparece', () {
    remote.emit(open: true);
    expect(notification.current, isNull);
    expect(calls.map((c) => c.method), isNot(contains('startMediaService')));
  });

  test('aparece a que começou por último; ao pausar, a que ainda toca', () {
    hymn.emit(open: true, playing: true);
    remote.emit(open: true, playing: true);
    expect(notification.current, remote);

    MediaSession.onPlayPause!(false);
    expect(remote.actions, ['pause']);
    expect(hymn.actions, isEmpty);

    remote.emit(playing: false);
    expect(notification.current, hymn);
  });

  test('pausada, continua para retomar; fechada, some', () {
    fundo.emit(open: true, playing: true);
    fundo.emit(playing: false);
    expect(notification.current, fundo);
    MediaSession.onPlayPause!(true);
    expect(fundo.actions, ['play']);

    fundo.emit(open: false);
    expect(notification.current, isNull);
    expect(
      calls.map((c) => c.method),
      containsAllInOrder(['startMediaService', 'stopMediaService', 'hide']),
    );
  });

  test('dispensar a notificação pausada não fecha a mídia', () {
    fundo.emit(open: true, playing: true);
    fundo.emit(playing: false);
    MediaSession.onDismiss!();
    expect(notification.current, isNull);
    expect(fundo.actions, isEmpty);

    fundo.emit(playing: true);
    expect(notification.current, fundo);
  });

  test('o sistema avança o progresso: só corrige quando desvia', () async {
    remote.emit(open: true, playing: true);
    for (var i = 1; i <= 10; i++) {
      now = now.add(const Duration(seconds: 1));
      remote.emit(position: Duration(seconds: i));
    }
    await pumpEventQueue();
    expect(sent('setPlaybackState'), hasLength(1));
    expect(sent('setPlaybackState').single['remote'], isTrue);

    remote.emit(position: const Duration(seconds: 90));
    await pumpEventQueue();
    expect(sent('setPlaybackState').last['positionMs'], 90000);
  });
}
