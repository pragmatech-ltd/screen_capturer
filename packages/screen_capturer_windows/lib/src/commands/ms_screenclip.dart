import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';
import 'package:screen_capturer_platform_interface/screen_capturer_platform_interface.dart';
import 'package:win32/win32.dart';

String screenClipUri(CaptureMode mode) => switch (mode) {
  CaptureMode.region => 'ms-screenclip://?clippingMode=Rectangle',
  CaptureMode.window => 'ms-screenclip://?clippingMode=Window',
  CaptureMode.screen => 'ms-screenclip://?type=snapshot',
};

const int _maxModules = 1024;

bool _isScreenClipping() {
  final hWnd = GetForegroundWindow();
  final lpdwProcessId = calloc<Uint32>();
  try {
    GetWindowThreadProcessId(hWnd, lpdwProcessId);
    final hProcess = OpenProcess(
      PROCESS_QUERY_INFORMATION | PROCESS_VM_READ,
      false,
      lpdwProcessId.value,
    ).value;
    if (hProcess.address == 0) {
      return false;
    }
    return _hasScreenClippingModule(hProcess);
  } finally {
    free(lpdwProcessId);
  }
}

bool _hasScreenClippingModule(HANDLE hProcess) {
  final hModules = calloc<Pointer>(_maxModules);
  final cbNeeded = calloc<Uint32>();
  final szModName = wsalloc(MAX_PATH);
  try {
    final enumerated = EnumProcessModules(
      hProcess,
      hModules,
      sizeOf<Pointer>() * _maxModules,
      cbNeeded,
    ).value;
    if (!enumerated) {
      return false;
    }
    final moduleCount = cbNeeded.value ~/ sizeOf<Pointer>();
    for (var i = 0; i < moduleCount && i < _maxModules; i++) {
      final hModule = HMODULE((hModules + i).value);
      if (GetModuleFileNameEx(hProcess, hModule, szModName, MAX_PATH).value !=
          0) {
        final moduleName = szModName.toDartString();
        if (moduleName.contains('ScreenClippingHost.exe') ||
            moduleName.contains('SnippingTool.exe')) {
          return true;
        }
      }
    }
    return false;
  } finally {
    free(szModName);
    free(hModules);
    free(cbNeeded);
    CloseHandle(hProcess);
  }
}

class _MsScreenclip with SystemScreenCapturer {
  @override
  Future<void> capture({
    required CaptureMode mode,
    String? imagePath,
    bool copyToClipboard = true,
    bool silent = true,
  }) async {
    await Clipboard.setData(const ClipboardData(text: ''));
    final operation = 'open'.toPcwstr();
    final file = screenClipUri(mode).toPcwstr();
    try {
      ShellExecute(null, operation, file, null, null, SW_SHOWNORMAL);
    } finally {
      free(operation);
      free(file);
    }
    await Future.delayed(const Duration(seconds: 1));

    while (_isScreenClipping()) {
      await Future.delayed(const Duration(milliseconds: 200));
    }

    if (imagePath != null) {
      await ScreenCapturerPlatform.instance.saveClipboardImageAsPngFile(
        imagePath: imagePath,
      );
    }
  }
}

final msScreenclip = _MsScreenclip();
