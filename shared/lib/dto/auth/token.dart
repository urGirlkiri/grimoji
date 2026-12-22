class AuthTokenResp {
  final String playerId;
  final String accessToken;
  final String refreshToken;
  final int expiresIn;

  const AuthTokenResp({
    required this.playerId,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
  });

  factory AuthTokenResp.fromJson(Map<String, dynamic> json) => AuthTokenResp(
    playerId: json['playerId'],
    accessToken: json['accessToken'],
    refreshToken: json['refreshToken'],
    expiresIn: json['expiresIn'],
  );

  Map<String, dynamic> toJson() => {
    'playerId': playerId,
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresIn': expiresIn,
  };
}
