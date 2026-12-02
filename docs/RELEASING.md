# Releasing SmartDock

SmartDock ships outside the Mac App Store: a Developer ID–signed, notarized app in a DMG.
People download it, drag it to Applications, and open it with no Gatekeeper warning.

## One-time setup (by hand)

1. **Join the Apple Developer Program** (paid, yearly) at developer.apple.com/programs.
   The free "Apple Development" certificate you use for local builds can't sign downloads.
2. **Create a Developer ID Application certificate.** Xcode > Settings > Accounts > your
   team > Manage Certificates > + > *Developer ID Application*. It lands in your login
   keychain. Check with `security find-identity -v -p codesigning`.
3. **Make an app-specific password** at account.apple.com > Sign-In and Security >
   App-Specific Passwords (name it "SmartDock notarization").
4. **Save notary credentials once** (Team ID is on developer.apple.com > Membership):

   ```sh
   xcrun notarytool store-credentials SmartDock --apple-id <your Apple ID> --team-id <TEAMID>
   ```

   It asks for the app-specific password and keeps it in your keychain.

## Each release

1. Set the version in `VERSION`. Pre-releases use semver: `0.1.0-alpha.1` → `0.1.0-alpha.2`
   … → `0.1.0-beta.1` → `0.1.0-rc.1` → `0.1.0`. The app's `CFBundleShortVersionString` gets
   the plain part (`0.1.0`), the full name goes in `SmartDockVersion` (shown in the menu),
   the DMG name and the release tag (`v0.1.0-alpha.1`). The build number is the commit count.
2. Run `./scripts/release.sh`. It:
   - builds a universal binary (Apple silicon + Intel),
   - assembles `dist/SmartDock.app` (bundle ID `app.smartdock.SmartDock`, icon, Info.plist),
   - signs with hardened runtime and `Config/SmartDock.entitlements`,
   - makes `dist/SmartDock-<version>.dmg`, notarizes it with Apple, staples the ticket,
   - checks it with Gatekeeper (`spctl`), and also writes a `.zip` and SHA-256 sums.
   `./scripts/release.sh --skip-notarize` makes a signed build without waiting for Apple.
3. Test the DMG on a Mac (or a new user account) that has never run SmartDock: open it,
   drag to Applications, launch, grant Accessibility.
4. Upload the DMG (see below).

## Where to host the download

You don't need your own site. Options, simplest first:

- **GitHub Releases**: create a release on a public repo and attach the DMG. The
  shinydock repo itself is private, so either make a small public repo just for releases
  (e.g. `smartdock-releases`) or make the main one public.
- **A simple landing page later** (GitHub Pages, Netlify, Vercel): free, links to the
  GitHub release. Useful for a product page and a stable download link.

Automatic updates (Sparkle with a signed appcast) are not built in yet; the first release
can ship without them and add them in 1.1.

## Entitlements and permissions

- Not sandboxed (it reads the Dock through Accessibility and other apps' local files).
- Hardened runtime with one exception: `com.apple.security.automation.apple-events`, for
  asking Xcode its open project (macOS still asks the person the first time).
- Accessibility is granted by the person in System Settings; no entitlement needed.
