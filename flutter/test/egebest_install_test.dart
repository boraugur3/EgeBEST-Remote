import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hbb/desktop/widgets/egebest_install_screen.dart';

void main() {
  testWidgets('technician setup explains account access and automatic updates', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 620));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var installed = false;
    await tester.pumpWidget(MaterialApp(home: EgebestInstallScreen(
        operator: true, busy: false, onInstall: () => installed = true, onClose: () {})));
    await tester.pumpAndSettle();
    expect(find.text('Çalışma alanınız hazır.'), findsOneWidget);
    expect(find.textContaining('Kurulum otomatik güncellemeleri etkinleştirir ve arka plan güncelleme hizmetini kurar.'), findsOneWidget);
    await tester.tap(find.text('Kur ve başla'));
    expect(installed, isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets('customer can start setup without selecting technical options', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 620));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var started = false;
    const preview = Key('preview');
    await tester.runAsync(() async {
      if (Platform.isWindows) {
        final bytes = await File('${Platform.environment['SystemRoot']}\\Fonts\\segoeui.ttf').readAsBytes();
        await (FontLoader('EgebestPreview')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
      await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    });
    await tester.pumpWidget(MaterialApp(theme: ThemeData(fontFamily: 'EgebestPreview'), home: RepaintBoundary(key: preview,
      child: EgebestInstallScreen(busy: false, onInstall: () => started = true, onClose: () {}))));
    await tester.runAsync(() => precacheImage(const AssetImage('assets/egebest-original.png'), tester.element(find.byType(EgebestInstallScreen))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Kur ve başla'), findsOneWidget);
    await tester.tap(find.text('Kur ve başla'));
    expect(started, isTrue);
    await tester.pumpAndSettle();
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(preview));
    await tester.runAsync(() async {
      final bitmap = await boundary.toImage(pixelRatio: 1);
      final data = await bitmap.toByteData(format: ui.ImageByteFormat.png);
      final file = File('../artifacts/egebest-install-preview.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
      bitmap.dispose();
    });
  });
}
