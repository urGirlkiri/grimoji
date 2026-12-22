class GuestAuthReq {
  final String deviceId;
  const GuestAuthReq({required this.deviceId});

  factory GuestAuthReq.fromJson(Map<String, dynamic> json) =>
      GuestAuthReq(deviceId: json['deviceId']);

  Map<String, dynamic> toJson() => {'deviceId': deviceId};
}
