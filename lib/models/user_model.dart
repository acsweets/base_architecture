/// 用户模型
class UserModel {
  final int id;
  final String username;
  final String? avatar;
  final String? email;
  final String? phone;

  UserModel({
    required this.id,
    required this.username,
    this.avatar,
    this.email,
    this.phone,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? 0,
      username: json['username'] ?? '',
      avatar: json['avatar'],
      email: json['email'],
      phone: json['phone'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'avatar': avatar,
      'email': email,
      'phone': phone,
    };
  }
}
