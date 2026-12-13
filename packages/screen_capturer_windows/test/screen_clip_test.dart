import 'package:flutter_test/flutter_test.dart';
import 'package:screen_capturer_platform_interface/screen_capturer_platform_interface.dart';
import 'package:screen_capturer_windows/screen_capturer_windows.dart';
import 'package:screen_capturer_windows/src/commands/ms_screenclip.dart';

void main() {
  test('when registered then Windows uses the screen clipping command', () {
    final original = ScreenCapturerPlatform.instance;
    addTearDown(() => ScreenCapturerPlatform.instance = original);
    ScreenCapturerWindows.registerWith();
    expect(
      ScreenCapturerPlatform.instance.systemScreenCapturer,
      same(msScreenclip),
    );
  });

  test(
    'when selecting a capture mode then the shell receives its Windows URI',
    () {
      expect(
        screenClipUri(CaptureMode.region),
        'ms-screenclip://?clippingMode=Rectangle',
      );
      expect(
        screenClipUri(CaptureMode.window),
        'ms-screenclip://?clippingMode=Window',
      );
      expect(
        screenClipUri(CaptureMode.screen),
        'ms-screenclip://?type=snapshot',
      );
    },
  );
}
