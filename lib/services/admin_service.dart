import 'package:firebase_auth/firebase_auth.dart';

class AdminService {
  final FirebaseAuth? auth;
  AdminService({this.auth});
  Future<bool> isAdmin() async {
    final user = (auth ?? FirebaseAuth.instance).currentUser;
    if (user == null) return false;
    return (await user.getIdTokenResult()).claims?['admin'] == true;
  }

  Future<void> requireAdmin() async {
    if (!await isAdmin()) {
      throw StateError('Apenas o administrador pode alterar serviços.');
    }
  }
}
