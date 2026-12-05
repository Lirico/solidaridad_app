import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:solidaridad_app/features/sales/data/receipt_printer.dart';
import 'package:solidaridad_app/features/sales/domain/receipt_defaults.dart';
import 'package:solidaridad_app/features/sales/domain/sale_model.dart';
import 'package:solidaridad_app/psdk/psdk_bridge.dart';

class MockPsdkBridge extends Mock implements PsdkBridge {}

OperationModel _operation() {
  return OperationModel(
    id: 'OP-1',
    productCode: 'GARRAFA_10',
    productLabel: 'Garrafa 10 kg',
    amount: 4,
    cardNumber: '6063007014007403',
    result: PaymentResult.approved,
    date: DateTime(2026, 10, 23, 12),
    couponNumber: '00000042',
    authorizationCode: 'A99881',
  );
}

ReceiptDefaults _defaults() {
  return ReceiptDefaults.forSale(
    terminalId: '05000042',
    merchantCode: '014114',
    merchantName: 'COMERCIO REAL',
    merchantAddress: 'Alem 100',
    merchantCity: 'Tolhuin',
    merchantTaxId: '30-71234567-8',
    operation: _operation(),
  );
}

void main() {
  late MockPsdkBridge bridge;
  late ReceiptPrinter printer;

  setUp(() {
    bridge = MockPsdkBridge();
    printer = ReceiptPrinter(psdk: bridge);
    when(
      () => bridge.initialize(),
    ).thenAnswer((_) async => <String, dynamic>{});
    when(() => bridge.tearDown()).thenAnswer((_) async => <String, dynamic>{});
    when(() => bridge.getStatus()).thenAnswer((_) async => <String, dynamic>{});
  });

  Future<PrintResult> printWithShortStartup() {
    return printer.printTicket(
      _operation(),
      defaults: _defaults(),
      initAttempts: 2,
      initRetryDelay: Duration.zero,
      readyTimeoutSec: 1,
    );
  }

  test(
    'un success sin sdiReady se reintenta y el segundo intento imprime',
    () async {
      var listens = 0;
      when(() => bridge.statusEvents).thenAnswer((_) {
        listens += 1;
        if (listens == 1) {
          return Stream<Map<String, dynamic>>.value(<String, dynamic>{
            'success': true,
            'sdiReady': false,
          });
        }
        return Stream<Map<String, dynamic>>.value(<String, dynamic>{
          'sdiReady': true,
        });
      });
      when(
        () => bridge.printHtml(any()),
      ).thenAnswer((_) async => <String, dynamic>{'ok': true});

      final PrintResult result = await printWithShortStartup();

      expect(result.ok, isTrue);
      expect(result.message, 'Original y copia impresos');
      verify(() => bridge.initialize()).called(2);
      verify(() => bridge.tearDown()).called(1);
      final captured = verify(() => bridge.printHtml(captureAny())).captured;
      expect(captured, hasLength(2));
      expect(captured.first as String, contains('COMERCIO REAL'));
      expect(captured.first as String, contains('30-71234567-8'));
      expect(captured.first as String, contains('00000042'));
      expect(captured.first as String, contains('A99881'));
      expect(captured.first as String, isNot(contains('Gas Austral')));
      expect(captured.first as String, isNot(contains('MOCK01')));
    },
  );

  test('PSDK_NOT_READY se reintenta y el segundo printHtml imprime', () async {
    when(
      () => bridge.getStatus(),
    ).thenAnswer((_) async => <String, dynamic>{'sdiReady': true});
    var prints = 0;
    when(() => bridge.printHtml(any())).thenAnswer((_) async {
      prints += 1;
      if (prints == 1) {
        throw PlatformException(
          code: 'PSDK_NOT_READY',
          message: 'SDI not ready',
        );
      }
      return <String, dynamic>{'ok': true};
    });

    final PrintResult result = await printer.printTicket(
      _operation(),
      defaults: _defaults(),
      initRetryDelay: Duration.zero,
    );

    expect(result.ok, isTrue);
    expect(result.message, 'Original y copia impresos');
    verify(() => bridge.printHtml(any())).called(3);
    verify(() => bridge.tearDown()).called(1);
    verifyNever(() => bridge.initialize());
  });

  test('agotar los intentos deja el mensaje de inicialización', () async {
    when(() => bridge.statusEvents).thenAnswer(
      (_) => Stream<Map<String, dynamic>>.value(<String, dynamic>{
        'success': true,
        'sdiReady': false,
      }),
    );

    final PrintResult result = await printWithShortStartup();

    expect(result.ok, isFalse);
    expect(result.message, 'No se pudo inicializar la impresora. Reintente.');
    verifyNever(() => bridge.printHtml(any()));
    verify(() => bridge.tearDown()).called(2);
  });

  test('un código de printHTML ya ejecutado no se reintenta', () async {
    when(
      () => bridge.getStatus(),
    ).thenAnswer((_) async => <String, dynamic>{'sdiReady': true});
    when(() => bridge.printHtml(any())).thenAnswer(
      (_) async => <String, dynamic>{'ok': false, 'result': 'ERR_PAPER'},
    );

    final PrintResult result = await printer.printTicket(
      _operation(),
      defaults: _defaults(),
    );

    expect(result.ok, isFalse);
    expect(result.message, 'La impresora no imprimió (código ERR_PAPER).');
    verify(() => bridge.printHtml(any())).called(1);
    verifyNever(() => bridge.tearDown());
  });

  test('la consulta de saldo imprime una sola copia cliente', () async {
    when(
      () => bridge.getStatus(),
    ).thenAnswer((_) async => <String, dynamic>{'sdiReady': true});
    when(
      () => bridge.printHtml(any()),
    ).thenAnswer((_) async => <String, dynamic>{'ok': true});

    final PrintResult result = await printer.printBalanceTicket(
      date: DateTime(2026, 11, 12, 17, 27, 4),
      defaults: ReceiptDefaults.forMerchant(
        terminalId: '05000042',
        merchantCode: '014114',
        merchantName: 'COMERCIO REAL',
        merchantAddress: 'Alem 100',
        merchantCity: 'Tolhuin',
        merchantTaxId: '30-71234567-8',
        batchNumber: 'ACTUAL',
      ),
      cardNumber: '6063007014007403',
      expirationDate: '2808',
      balances: const <ProductQuantity>[
        ProductQuantity(
          product: ProductInfo(
            code: 'GARRAFA_10',
            label: 'Garrafa 10 kg',
            unit: ProductUnit(singular: 'unidad', plural: 'unidades'),
          ),
          quantity: 10,
        ),
        ProductQuantity(
          product: ProductInfo(
            code: 'GRANEL',
            label: 'Granel',
            unit: ProductUnit(singular: 'm3', plural: 'm3'),
          ),
          quantity: 2.5,
        ),
      ],
    );

    expect(result.ok, isTrue);
    final String html =
        verify(() => bridge.printHtml(captureAny())).captured.single as String;
    expect(html, contains('CONSULTA SALDO'));
    expect(html, contains('COPIA CLIENTE'));
    expect(html, contains('COMERCIO REAL'));
    expect(html, contains('Alem 100, Tolhuin'));
    expect(html, contains('Comercio: 014114'));
    expect(html, contains('Lote: ACTUAL'));
    expect(html, contains('Garrafa 10 kg: 10 unidades'));
    expect(html, contains('Granel: 2,5 m3'));
    expect(html, isNot(contains('KG 101.00')));
    expect(html, isNot(contains('ORIGINAL COMERCIO')));
    expect(html, isNot(contains('Gas Austral')));
  });

  test('el cierre de lote imprime una sola copia del HTML recibido', () async {
    when(
      () => bridge.getStatus(),
    ).thenAnswer((_) async => <String, dynamic>{'sdiReady': true});
    when(
      () => bridge.printHtml(any()),
    ).thenAnswer((_) async => <String, dynamic>{'ok': true});

    const html = '<html><body>CIERRE DE LOTE</body></html>';
    final result = await printer.printBatchClose(html);

    expect(result.ok, isTrue);
    verify(() => bridge.printHtml(html)).called(1);
  });
}
