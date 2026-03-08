/// 用户模型
/// 从 /profile HTML 页面解析得到的用户信息
class UserModel {
  final int id;
  final String username;
  final String? avatar;
  final String? email;
  final String? phone;

  /// VIP 状态描述（如"期限VIP"）
  final String? vipStatus;

  /// VIP 到期时间（如"2026年03月09日 00:00"）
  final String? vipExpiry;

  /// 加入时间（如"2025年10月31日"）
  final String? joinDate;

  /// 最后登录时间（如"2026年03月08日 15:11"）
  final String? lastLogin;

  /// 阅读历史
  final List<ReadingHistory> readingHistory;

  UserModel({
    required this.id,
    required this.username,
    this.avatar,
    this.email,
    this.phone,
    this.vipStatus,
    this.vipExpiry,
    this.joinDate,
    this.lastLogin,
    this.readingHistory = const [],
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

/// 阅读历史条目
class ReadingHistory {
  final String title;
  final String url;
  final String? time;

  const ReadingHistory({required this.title, required this.url, this.time});
}
