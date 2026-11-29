# Google authentication setup

The app remains guest-first. **Connect Google account** uses Supabase manual
identity linking and must preserve the current `auth.uid()`. **Sign in to an
existing Google account** is a separate, explicit account-switch action. A
Google identity conflict never merges, transfers, deletes, or rewrites player
data. The game profile remains authoritative; Google name/photo metadata is not
copied into it.

## Provider configuration

Google Cloud needs three OAuth clients:

- Web client: configured in the Supabase Google provider and supplied locally
  as `GOOGLE_WEB_CLIENT_ID` (the native ID-token audience/server client ID).
- Android client: package `com.duyhtp.ailakegiamao` plus signing SHA-1. The
  current client covers debug signing only. Release/Play App Signing SHA-1 needs
  its own matching Android OAuth configuration before production release.
- iOS client: bundle ID `com.duyhtp.ailakegiamao`, supplied locally as
  `GOOGLE_IOS_CLIENT_ID`; its reversed ID is supplied as
  `GOOGLE_IOS_REVERSED_CLIENT_ID` for the callback URL scheme.

Client IDs are configuration identifiers. Never add the Web Client Secret,
provider tokens, Supabase service-role key, or a full auth session to Flutter.
The three IDs live in ignored `config/production.local.json`. Run
`tool/prepare_local_oauth_config.sh` to generate the ignored
`ios/Flutter/OAuth.local.xcconfig`; never edit generated Flutter xcconfig.

Supabase production must keep Google provider, anonymous sign-ins, new-user
signup, and Allow Manual Linking enabled. OAuth consent remains in Testing mode
with explicit Test Users for M12; publishing/verification is separate release
work.

## Manual verification

For guest linking, record only the user ID (never tokens), profile totals, room
and game state. Connect the configured Google test user and confirm the user ID,
profile, XP, coins, history and entitlement state remain unchanged. Restart and
confirm the linked session and recovery state survive.

Separately choose the returning-account action, acknowledge the warning, and
confirm the previously linked Supabase account/profile is restored. Also test
cancel, offline/provider failure, repeated taps and an identity already linked
to another account. The conflict must leave the guest usable.

Android emulator testing uses the debug SHA-1. iOS Simulator can validate UI,
callback and configured test-user flow, but a real iOS device test remains
required before release.

## M12 pre-auth and returning-login verification

Startup restores an existing session. With no session, onboarding first offers
Continue as guest or Sign in to existing Google account. Only the guest action
creates an anonymous account. Returning sign-in retrieves the authoritative user,
checks its UID against the sign-in response and current session, and requires a
Google identity before caching it. A Google account without a game profile enters
the existing explicit name/avatar onboarding; no profile is copied or created
until the user submits it.

Manual Android E2E (do not run automatically):

1. Record the existing TestGoogle UID and profile values in Dashboard.
2. Install/run the updated debug app using the existing local configuration:
   `flutter run -d emulator-5554 --dart-define-from-file=config/production.local.json`.
   Stop that run before clearing data.
3. Clear only this debug app's local data:
   `adb -s emulator-5554 shell pm clear com.duyhtp.ailakegiamao`.
   This removes all local app preferences/session, not the Supabase user or
   profile. Do not reset the emulator, delete users, or unlink identities.
4. Run the same Flutter command again. Confirm both pre-auth choices appear and
   no anonymous user is created just by opening the app.
5. Choose existing Google login and select the Google account already attached
   to TestGoogle. Confirm TestGoogle, avatar, XP, coins and history are restored;
   open Profile and verify Google connected.
6. To prove UID equality, use a debugger breakpoint in `_fetchIdentity` after
   `fetchIdentity()` completes. Evaluate only
   `remote?.id == '<existing TestGoogle UID>'`, `remote?.isAnonymous`, and
   `remote?.googleConnected`. Expected: true, false, true. Do not expand or
   print sessions, credentials, HTTP headers or tokens.
7. Separately repeat the local-data-clear procedure and choose Continue as guest.
   Confirm anonymous creation occurs only after that tap, followed by the existing
   username/avatar form. Completing that form intentionally creates a new guest
   profile; it must not affect TestGoogle. Do not link Google in this test.
