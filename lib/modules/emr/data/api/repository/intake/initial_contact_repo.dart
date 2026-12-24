class InitialContactRepo{
  static String initialcontact = '/initial-contact/patient';
  static String patchInitialContact = '/initial-contact';

  static  String getInitialContact({required int ptId}){
    return "$initialcontact/$ptId";
  }

  /// The RIS intro call as text (docs/intro-call-transcript-backend-spec.md).
  static String getIntroCallTranscript({required int ptId}) {
    return "$initialcontact/$ptId/intro-call-transcript";
  }

  static  String patchInitialContactWithId({required int Id}){
    return "$patchInitialContact/$Id";
  }

  static  String postInitialContactWithId(){
    return "$patchInitialContact";
  }
}