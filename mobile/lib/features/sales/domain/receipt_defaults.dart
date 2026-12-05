import 'sale_model.dart';

/// Datos del comprobante que no viajan en la operación.
///
/// El comercio sale de la cuenta. El cupón y la autorización salen de
/// [OperationModel]. La terminal es la instalación usada en el login.
/// El emisor, la moneda y el plan son fijos de este flujo.
class ReceiptDefaults {
  static const String issuer = 'Solidaridad';
  static const String currencyCode = 'ARS';
  static const String installmentCount = '1';
  static const String planName = 'Contado';

  final String issuerName;
  final String terminalId;
  final String establishmentName;
  final String establishmentAddress;
  final String establishmentCuit;
  final String establishmentCode;
  final String couponNumber;
  final String batchNumber;
  final String authorizationCode;
  final String currency;
  final String installments;
  final String installmentPlan;
  final String originalChargeNumber;

  const ReceiptDefaults({
    required this.issuerName,
    required this.terminalId,
    required this.establishmentName,
    required this.establishmentAddress,
    required this.establishmentCuit,
    required this.establishmentCode,
    required this.couponNumber,
    required this.batchNumber,
    required this.authorizationCode,
    required this.currency,
    required this.installments,
    required this.installmentPlan,
    required this.originalChargeNumber,
  });

  /// Arma el comprobante de [operation] con el comercio vigente de la cuenta.
  ///
  /// La ciudad se agrega a la dirección, en la misma línea. Sin `receipt`,
  /// el cupón y la autorización quedan vacíos.
  factory ReceiptDefaults.forSale({
    required String terminalId,
    required String merchantCode,
    required String merchantName,
    required String merchantAddress,
    required String merchantCity,
    required String merchantTaxId,
    required OperationModel operation,
  }) {
    return ReceiptDefaults(
      issuerName: issuer,
      terminalId: terminalId,
      establishmentName: merchantName,
      establishmentAddress: printedAddress(merchantAddress, merchantCity),
      establishmentCuit: merchantTaxId,
      establishmentCode: merchantCode,
      couponNumber: operation.couponNumber ?? '',
      batchNumber: '',
      authorizationCode: operation.authorizationCode ?? '',
      currency: currencyCode,
      installments: installmentCount,
      installmentPlan: planName,
      originalChargeNumber: '',
    );
  }

  /// Arma un comprobante no asociado a una venta con el comercio vigente.
  factory ReceiptDefaults.forMerchant({
    required String terminalId,
    required String merchantCode,
    required String merchantName,
    required String merchantAddress,
    required String merchantCity,
    required String merchantTaxId,
    String batchNumber = '',
  }) {
    return ReceiptDefaults(
      issuerName: issuer,
      terminalId: terminalId,
      establishmentName: merchantName,
      establishmentAddress: printedAddress(merchantAddress, merchantCity),
      establishmentCuit: merchantTaxId,
      establishmentCode: merchantCode,
      couponNumber: '',
      batchNumber: batchNumber,
      authorizationCode: '',
      currency: currencyCode,
      installments: installmentCount,
      installmentPlan: planName,
      originalChargeNumber: '',
    );
  }

  static String printedAddress(String address, String city) {
    final street = address.trim();
    final locality = city.trim();
    if (street.isEmpty) return locality;
    if (locality.isEmpty) return street;
    return '$street, $locality';
  }
}
