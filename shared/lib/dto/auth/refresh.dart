class RefreshReq {
  final String refreshToken;
  const RefreshReq({required this.refreshToken});

  factory RefreshReq.fromJson(Map<String, dynamic> json) =>
      RefreshReq(refreshToken: json['refreshToken']);

  Map<String, dynamic> toJson() => {'refreshToken': refreshToken};
}
