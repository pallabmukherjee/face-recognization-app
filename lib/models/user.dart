class User {
  final int id;
  final String name;
  final String email;
  final String? username;
  final String? avatar;
  final String? employmentDetails; // This could be a complex object, simplifying for now

  User({
    required this.id,
    required this.name,
    required this.email,
    this.username,
    this.avatar,
    this.employmentDetails,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      username: json['username'],
      avatar: json['avatar'],
      employmentDetails: json['employment_details'] != null ? json['employment_details'].toString() : null, // Simplified
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'username': username,
      'avatar': avatar,
      'employment_details': employmentDetails,
    };
  }
}
