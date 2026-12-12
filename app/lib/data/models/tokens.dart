class Tokens {
  const Tokens({
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpira,
    required this.nombreCompleto,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime accessTokenExpira;
  final String nombreCompleto;

  /// Formato de la API (TokensResponse en .NET, serializado en camelCase).
  factory Tokens.fromApi(Map<String, dynamic> json) => Tokens(
    accessToken: json['accessToken'] as String,
    refreshToken: json['refreshToken'] as String,
    accessTokenExpira: DateTime.parse(json['accessTokenExpiraUtc'] as String),
    nombreCompleto: json['nombreCompleto'] as String,
  );

  /// Formato con el que lo guardamos en el almacenamiento seguro.
  factory Tokens.fromJson(Map<String, dynamic> json) => Tokens(
    accessToken: json['access'] as String,
    refreshToken: json['refresh'] as String,
    accessTokenExpira: DateTime.parse(json['expira'] as String),
    nombreCompleto: json['nombre'] as String,
  );

  Map<String, dynamic> toJson() => {
    'access': accessToken,
    'refresh': refreshToken,
    'expira': accessTokenExpira.toIso8601String(),
    'nombre': nombreCompleto,
  };
}
