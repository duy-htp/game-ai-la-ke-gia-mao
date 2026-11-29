class AuthIdentity {
  const AuthIdentity({
    required this.id,
    this.isAnonymous = true,
    this.googleConnected = false,
  });

  final String id;
  final bool isAnonymous;
  final bool googleConnected;
}
