class UserProfile {
  final String uid;
  final String name;
  final int age;
  final String gender;
  final String bloodGroup;
  final String height;
  final String email;
  final String photoUrl;
  final String emergencyContact;
  final List<String> medicalHistory;
  final List<String> allergies;
  final DateTime? createdAt;

  const UserProfile({
    required this.uid,
    required this.name,
    required this.age,
    required this.gender,
    this.bloodGroup = '',
    this.height = '',
    this.email = '',
    this.photoUrl = '',
    this.emergencyContact = '',
    this.medicalHistory = const [],
    this.allergies = const [],
    this.createdAt,
  });

  factory UserProfile.empty(String uid) =>
      UserProfile(uid: uid, name: '', age: 0, gender: '');

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
    uid: map['uid'] ?? '',
    name: map['name'] ?? '',
    age: (map['age'] ?? 0) as int,
    gender: map['gender'] ?? '',
    bloodGroup: map['bloodGroup'] ?? '',
    height: map['height'] ?? '',
    email: map['email'] ?? '',
    photoUrl: map['photoUrl'] ?? '',
    emergencyContact: map['emergencyContact'] ?? '',
    medicalHistory: List<String>.from(map['medicalHistory'] ?? []),
    allergies: List<String>.from(map['allergies'] ?? []),
  );

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'name': name,
    'age': age,
    'gender': gender,
    'bloodGroup': bloodGroup,
    'height': height,
    'email': email,
    'photoUrl': photoUrl,
    'emergencyContact': emergencyContact,
    'medicalHistory': medicalHistory,
    'allergies': allergies,
  };

  UserProfile copyWith({
    String? name,
    int? age,
    String? gender,
    String? bloodGroup,
    String? height,
    String? email,
    String? photoUrl,
    String? emergencyContact,
    List<String>? medicalHistory,
    List<String>? allergies,
  }) => UserProfile(
    uid: uid,
    name: name ?? this.name,
    age: age ?? this.age,
    gender: gender ?? this.gender,
    bloodGroup: bloodGroup ?? this.bloodGroup,
    height: height ?? this.height,
    email: email ?? this.email,
    photoUrl: photoUrl ?? this.photoUrl,
    emergencyContact: emergencyContact ?? this.emergencyContact,
    medicalHistory: medicalHistory ?? this.medicalHistory,
    allergies: allergies ?? this.allergies,
    createdAt: createdAt,
  );

  bool get isComplete => name.isNotEmpty;
}
