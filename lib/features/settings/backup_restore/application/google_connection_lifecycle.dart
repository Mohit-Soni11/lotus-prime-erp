import '../data/google_drive_auth.dart';

Future<bool> clearUnownedGoogleConnection({
  required GoogleDriveAuth auth,
  required Future<bool> Function() hasOwnerAccount,
}) async {
  if (await hasOwnerAccount() || !auth.connected) return false;
  await auth.forgetLocalConnection();
  return true;
}
