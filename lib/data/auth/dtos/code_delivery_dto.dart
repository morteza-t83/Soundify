class CodeDeliveryDto {
  const CodeDeliveryDto({this.resendAfter});

  factory CodeDeliveryDto.fromJson(Object? json) {
    final seconds = json is Map ? json['resend_after'] : null;
    return CodeDeliveryDto(
      resendAfter: seconds is int && seconds >= 0 && seconds <= 9223372036854
          ? Duration(seconds: seconds)
          : null,
    );
  }

  final Duration? resendAfter;
}
