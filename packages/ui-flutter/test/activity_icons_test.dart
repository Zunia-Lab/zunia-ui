import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zunia_ui/zunia_ui.dart';

Widget _host(Widget child) => MaterialApp(
      theme: ZuniaTheme.dark(),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  test('every icon has a path that parses inside the 256 grid', () {
    for (final name in ZuniaActivityIconName.values) {
      expect(zuniaActivityIconPaths[name], isNotNull, reason: '$name has no path');
      final bounds = zuniaActivityIconPath(name).getBounds();
      expect(bounds.isEmpty, isFalse, reason: '$name parsed to nothing');
      // Arcs become cubics, so an edge drawn at 256 may land a hair past it.
      expect(bounds.left, greaterThanOrEqualTo(-0.5), reason: '$name');
      expect(bounds.top, greaterThanOrEqualTo(-0.5), reason: '$name');
      expect(bounds.right, lessThanOrEqualTo(256.5), reason: '$name');
      expect(bounds.bottom, lessThanOrEqualTo(256.5), reason: '$name');
      // A real glyph, not a stray point: each spans most of the grid.
      expect(bounds.width, greaterThan(100), reason: '$name');
    }
  });

  testWidgets('each kind draws its own icon, and a failure draws x-circle',
      (tester) async {
    late BuildContext context;
    await tester.pumpWidget(_host(Builder(builder: (c) {
      context = c;
      return const SizedBox();
    })));
    final icons = {
      for (final kind in ZuniaActivityKind.values)
        kind: zuniaActivityPresentation(context, kind: kind).iconName,
    };
    expect(icons[ZuniaActivityKind.contract], ZuniaActivityIconName.fileCode);
    expect(icons[ZuniaActivityKind.swap], ZuniaActivityIconName.arrowsDownUp);
    expect(icons.values.toSet().length, ZuniaActivityKind.values.length,
        reason: 'two kinds share an icon');
    expect(
      zuniaActivityPresentation(context, kindName: 'contract', success: false)
          .iconName,
      ZuniaActivityIconName.xCircle,
    );
    expect(zuniaActivityPresentation(context, kindName: 'contract').kind,
        ZuniaActivityKind.contract);
  });

  testWidgets('the activity row draws an icon, not a text character',
      (tester) async {
    await tester.pumpWidget(_host(const ZuniaActivityRow(
      title: 'Deposit contribution',
      subtitle: 'on Safrimba',
      amount: '-5 USDC',
      kind: ZuniaActivityKind.contract,
    )));
    expect(find.byType(ZuniaActivityIcon), findsOneWidget);
    expect(find.text('{}'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('message icons follow the React messageActivityGlyph', () {
    ZuniaActivityIconName? icon(String type) =>
        zuniaMessageActivityGlyph(type)?.iconName;
    expect(icon('/ibc.core.client.v1.MsgUpdateClient'),
        ZuniaActivityIconName.arrowsClockwise);
    expect(icon('MsgTimeout'), ZuniaActivityIconName.timer);
    expect(icon('MsgAcknowledgement'), ZuniaActivityIconName.arrowUUpLeft);
    expect(icon('/cosmwasm.wasm.v1.MsgExecuteContract'),
        ZuniaActivityIconName.fileCode);
    expect(icon('MsgStoreCode'), ZuniaActivityIconName.fileCode);
    expect(icon('MsgGrant'), ZuniaActivityIconName.key);
    expect(icon('MsgExec'), ZuniaActivityIconName.key);
    expect(icon('MsgLockTokens'), ZuniaActivityIconName.lockSimple);
    expect(icon('MsgCreateDenom'), ZuniaActivityIconName.coin);
    expect(icon('MsgSomethingNew'), ZuniaActivityIconName.dotsThree);
    // Kinds that already have an icon keep it.
    expect(zuniaMessageActivityGlyph('/cosmos.bank.v1beta1.MsgSend'), isNull);
    expect(zuniaMessageActivityGlyph('MsgSwapExactAmountIn'), isNull);
    expect(zuniaMessageActivityGlyph(''), isNull);
  });
}
