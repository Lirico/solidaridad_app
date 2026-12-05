import 'package:flutter_test/flutter_test.dart';
import 'package:solidaridad_app/features/sales/domain/receipt_defaults.dart';
import 'package:solidaridad_app/features/sales/domain/receipt_formatter.dart';
import 'package:solidaridad_app/features/sales/domain/sale_model.dart';

ReceiptDefaults _defaults() {
  return const ReceiptDefaults(
    terminalId: '05000042',
    issuerName: 'Solidaridad',
    establishmentName: 'COMERCIO REAL',
    establishmentAddress: 'Alem 100, Tolhuin',
    establishmentCuit: '30-71234567-8',
    establishmentCode: '014114',
    couponNumber: '00000042',
    batchNumber: '000007',
    authorizationCode: 'A99881',
    currency: 'ARS',
    installments: '1',
    installmentPlan: 'Contado',
    originalChargeNumber: '00000042',
  );
}

OperationModel _operation({
  PaymentResult result = PaymentResult.underReview,
  String card = '6063007014007403',
  String? userMessage = 'Verifique con casa central.',
  String? responseCode,
}) {
  return OperationModel(
    id: 'OP-REF-123',
    productCode: 'GARRAFA_10',
    productLabel: 'Garrafa 10 kg',
    amount: 4,
    cardNumber: card,
    result: result,
    date: DateTime(2026, 10, 14, 15, 30, 5),
    userMessage: userMessage,
    responseCode: responseCode,
  );
}

void main() {
  test(
    'el comprobante de verificación contiene trazabilidad y advertencia',
    () {
      final defaults = _defaults();
      final text = ReceiptFormatter.toPlainText(_operation(), defaults);
      final html = ReceiptFormatter.toHtml(_operation(), defaults);

      expect(text, contains('COMPROBANTE DE VERIFICACIÓN'));
      expect(text, contains('Op: OP-REF-123'));
      expect(text, contains('14/10/2026'));
      expect(text, contains('15:30:05'));
      expect(text, isNot(contains('Fecha:')));
      expect(text, isNot(contains('Hora:')));
      expect(text, contains(_defaults().establishmentName));
      expect(text, isNot(contains('Comercio:')));
      expect(text, contains('Terminal: ${defaults.terminalId}'));
      expect(text, contains('Importe:'));
      expect(text, contains('6063007*****7403'));
      expect(text, contains('No cobre nuevamente'));
      expect(text, contains('Venta'));
      expect(text, contains('Firma:'));
      expect(text, contains('.' * 48));
      expect(html, contains('Firma: ${'.' * 32}'));
      expect(
        html,
        contains(
          '<br/><br/><br/><br/><br/><br/><br/><br/><br/><br/><br/><br/>',
        ),
      );
      expect(text, isNot(contains('Gracias')));
      expect(text, isNot(contains('Tipo:')));
      expect(text, isNot(contains('Cargo original')));
    },
  );

  test('el texto y el HTML incluyen el comercio y la autorización', () {
    final defaults = _defaults();
    final text = ReceiptFormatter.toPlainText(_operation(), defaults);
    final html = ReceiptFormatter.toHtml(_operation(), defaults);

    for (final value in [
      defaults.issuerName,
      defaults.establishmentAddress,
      defaults.establishmentCuit,
      defaults.establishmentCode,
      defaults.couponNumber,
      defaults.batchNumber,
      defaults.authorizationCode,
      defaults.currency,
      defaults.installments,
      defaults.installmentPlan,
      'Verifique con casa central.',
    ]) {
      expect(text, contains(value));
      expect(html, contains(value));
    }
  });

  test('un rechazo dice Denegada con el código y el motivo, sin firma', () {
    final operation = _operation(
      result: PaymentResult.declined,
      userMessage: 'CVV Inválido',
      responseCode: '05',
    );
    final text = ReceiptFormatter.toPlainText(operation, _defaults());
    final html = ReceiptFormatter.toHtml(operation, _defaults());

    expect(text, contains('Denegada (05)'));
    expect(html, contains('Denegada (05)'));
    expect(text, contains('CVV Inválido'));
    expect(html, contains('CVV Inválido'));
    expect(text, isNot(contains('Mensaje:')));
    expect(html, isNot(contains('Mensaje:')));
    expect(text, isNot(contains('Firma:')));
    expect(html, isNot(contains('Firma:')));
    expect(text, contains('Cupón: 00000042'));
    expect(text, contains('Autorización: A99881'));
  });

  test('un rechazo sin código queda en Denegada', () {
    final text = ReceiptFormatter.toPlainText(
      _operation(result: PaymentResult.declined, userMessage: null),
      _defaults(),
    );

    expect(text, contains('Denegada'));
    expect(text, isNot(contains('Denegada (')));
    expect(text, isNot(contains('Firma:')));
  });

  test('el cargo original solo aparece en una anulación', () {
    final sale = ReceiptFormatter.toPlainText(
      _operation(result: PaymentResult.approved, userMessage: null),
      _defaults(),
    );
    final voided = ReceiptFormatter.toPlainText(
      _operation(result: PaymentResult.voided, userMessage: null),
      _defaults(),
    );

    expect(sale, contains('Venta'));
    expect(sale, isNot(contains('Tipo:')));
    expect(sale, isNot(contains('Cargo original')));
    expect(voided, contains('Anulación'));
    expect(voided, contains('Cargo original: 00000042'));
  });

  test('sin lote ni cargo original esas líneas no se imprimen', () {
    final defaults = ReceiptDefaults(
      terminalId: '05000042',
      issuerName: 'Solidaridad',
      establishmentName: 'COMERCIO REAL',
      establishmentAddress: 'Alem 100, Tolhuin',
      establishmentCuit: '30-71234567-8',
      establishmentCode: '014114',
      couponNumber: '',
      batchNumber: '',
      authorizationCode: '',
      currency: 'ARS',
      installments: '1',
      installmentPlan: 'Contado',
      originalChargeNumber: '',
    );
    final operation = _operation(
      result: PaymentResult.voided,
      userMessage: null,
    );
    final text = ReceiptFormatter.toPlainText(operation, defaults);
    final html = ReceiptFormatter.toHtml(operation, defaults);

    expect(text, contains('Cupón:'));
    expect(text, contains('Autorización:'));
    expect(text, isNot(contains('Lote:')));
    expect(text, isNot(contains('Cargo original')));
    expect(html, isNot(contains('Lote:')));
    expect(html, isNot(contains('Cargo original')));
    expect(text, isNot(contains('Gas Austral')));
    expect(text, isNot(contains('MOCK01')));
  });

  test(
    'la venta aprobada separa original del comercio y copia del cliente',
    () {
      final operation = _operation(
        result: PaymentResult.approved,
        userMessage: null,
      );
      final defaults = _defaults();
      final original = ReceiptFormatter.toHtml(
        operation,
        defaults,
        copy: ReceiptCopy.merchant,
      );
      final customer = ReceiptFormatter.toHtml(
        operation,
        defaults,
        copy: ReceiptCopy.customer,
      );

      expect(original, contains('Aprobada'));
      expect(
        original.indexOf('Firma:'),
        lessThan(original.indexOf('ORIGINAL COMERCIO')),
      );
      expect(original, isNot(contains('COPIA CLIENTE')));

      expect(
        customer.indexOf('Aprobada'),
        lessThan(customer.indexOf('COPIA CLIENTE')),
      );
      expect(customer, isNot(contains('Firma:')));
      expect(
        customer,
        contains(
          '<br/><br/><br/><br/><br/><br/><br/><br/><br/><br/><br/><br/>',
        ),
      );
    },
  );

  test('verificación y anulación siguen en un ticket con firma', () {
    final defaults = _defaults();
    for (final result in [PaymentResult.underReview, PaymentResult.voided]) {
      final html = ReceiptFormatter.toHtml(
        _operation(result: result, userMessage: null),
        defaults,
      );
      expect(html, contains('Firma:'));
      expect(html, isNot(contains('ORIGINAL COMERCIO')));
      expect(html, isNot(contains('COPIA CLIENTE')));
    }
  });

  test('el HTML de verificación nunca contiene el PAN completo', () {
    const pan = '6063007014007403';
    final html = ReceiptFormatter.toHtml(_operation(card: pan), _defaults());

    expect(html, contains('COMPROBANTE DE VERIFICACIÓN'));
    expect(html, contains('No cobre nuevamente'));
    expect(html, contains('6063007*****7403'));
    expect(html, isNot(contains(pan)));
  });

  test('un PAN que ya viene recortado conserva los últimos 4', () {
    expect(ReceiptFormatter.maskPan('•••• 7403'), '•••• 7403');
    expect(ReceiptFormatter.maskPan('6063007*****7403'), '6063007*****7403');
  });
}
