# DAYLO photo sync

DAYLO continues to use Firebase Authentication and Firestore. The Supabase project `daylo` (Singapore) stores private binary images in `daylo-private-photos` using the deployed `daylo-photos` Edge Function. No Supabase account login or Firebase paid plan is needed for this architecture.

- The Flutter client sends its current Firebase ID token and the Supabase publishable API key.
- The function validates Firebase-issued tokens, checks the authenticated Firebase account, and derives the storage namespace from the verified UID, never from client-provided UID.
- Storage is private with no direct client object policies. The service-role credential remains in the Edge Function environment. Never expose that credential in Flutter.
- The function explicitly verifies Firebase tokens itself, so its Supabase gateway `verify_jwt` setting is false by design.
- Canon photos are immutable cloud objects (2 MiB maximum), with Hive as an optional offline cache. Avatars are 512 KiB maximum. A removed avatar has a server-side tombstone so older clients do not re-upload it.
- Existing local photos are migrated without overwriting a cloud object when the original device is online, at sign-in/home load or when a memory is opened. Photos already lost from device storage cannot be recovered.
- The existing Firestore `photoStorage: local` field is intentionally preserved for compatibility with current Firestore rules, which are not stored in this repository. Actual reads/writes use the synced photo service.
- Public avatar thumbnails are still managed by the existing explicit Share Avatar feature. Canon photos remain private; sharing a private memory/history with friends is not enabled by this storage change.
- New uploads require Internet access. Firebase user profile deletion locks block uploads. On account deletion the cloud photos are purged before private Firestore collections and Firebase Auth are deleted. Failed per-memory cleanup is retried on a later home/session load from the device that initiated deletion.
- This project uses existing `http` and Firebase packages, so no dependency or lockfile update is required.

## Test on two devices before deploying the client

1. Pull `finalization/pre-hosting`. Run `flutter pub get`, `flutter analyze` and `flutter test`.
2. Run DAYLO in Chrome or on Android. Sign in to a test account and upload an avatar and complete a quest with a photo.
3. In an incognito window or another device, sign into that same account. Confirm the avatar and Lore Vault photo are visible.
4. Sign in to a different account. Confirm it cannot see the first account’s private photos. The function should reject unauthenticated and forged-token requests.
5. Replace the Canon photo, remove the avatar, and verify the other device shows the new state after reopening. Check photo deletion and account deletion with a disposable test account only.
6. Sign in on the original device containing older local photos while online; wait for background sync, then open the same account on another device.
7. Check Supabase Storage and usage (the user's project is on the free setup). Test error handling when offline or out of quota. Do not clear local storage until older photos have synced.

The edge function and private bucket have been set up; cross-device behavior requires the Flutter runtime and a real Firebase test login to be verified.
