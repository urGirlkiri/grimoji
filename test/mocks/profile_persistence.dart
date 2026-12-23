import 'package:flutter_test/flutter_test.dart';
import 'package:grimoji/game/profile/models/profile_data.dart';
import 'package:grimoji/game/profile/persistance/persistence.dart';

class MockProfilePersistence implements ProfilePersistence {
  MockProfilePersistence(this.profile);

  ProfileData profile;

  @override
  Future<ProfileData> loadProfile() async => profile;

  @override
  Future<void> saveProfile(ProfileData value) async {
    profile = value;
  }
}
