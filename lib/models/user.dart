
class User {
  final int? id;
  final String username;
  final String password;
  final String? firebaseUid;

  User({
    this.id,
    required this.username,
    required this.password,
    this.firebaseUid,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'password': password,
      'firebaseUid': firebaseUid,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'],
      username: map['username'],
      password: map['password'],
      firebaseUid: map['firebaseUid'],
    );
  }
}
