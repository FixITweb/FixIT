import '../../data/models/profile_model.dart';

abstract class ProfileEvent {}

class LoadProfile extends ProfileEvent {}

/// The profile was saved elsewhere (the edit sheet); show the new values.
class ProfileReplaced extends ProfileEvent {
  final ProfileModel profile;
  ProfileReplaced(this.profile);
}
