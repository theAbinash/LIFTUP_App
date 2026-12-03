class UserEntity {

  final int? id;
  final String? firebaseUid;
  final String personUserName;
  final String personEmail;
  final String personUserPassword;
  final String? phoneNumber;
  final String? token;

  const UserEntity({
    this.id,
    this.firebaseUid,
    required this.personUserName,
    required this.personEmail,
    required this.personUserPassword,
    this.phoneNumber,
    this.token,
  });
}