# Call Warning (consent-based)

Your friend installs the iOS app and allows notifications. You send warnings from the admin page. He can delete the app at any time.

## Levels
1. Soft: normal notification with default sound.
2. Loud: Time Sensitive notification (breaks through Focus modes). Sound is the default alert sound; iOS does not let any app override the silent switch without Critical Alerts.
3. Extreme: Time Sensitive and re-sent every 30 s (max 20) until he opens the app and types your phrase or `123`. A full-screen red screen appears when he opens the app. iOS cannot force the app open.

## Setup (needs a Mac with Xcode and a paid Apple Developer account)
1. Apple Developer: create an App ID with Push Notifications, then an APNs Auth Key (.p8). Note Team ID, Key ID.
2. `ios/Sources/Config.swift`: set `serverURL` and `appKey`. Change the bundle id in `ios/project.yml` to yours (it must equal `APNS_BUNDLE_ID`).
3. `cd ios && brew install xcodegen && xcodegen && open CallWarning.xcodeproj`, set your Team under Signing, install on his iPhone (cable, TestFlight or ad hoc).
4. Server (Node 18+, no dependencies, must be reachable over HTTPS): set the variables from `server/.env.example`, then `node server.js`. Open the server URL, enter ADMIN_KEY.
5. `APNS_SANDBOX=1` for Xcode-installed builds, `0` for TestFlight/App Store.

Critical Alerts (sound over silent mode) need an Apple-approved entitlement. When you have it, add `com.apple.developer.usernotifications.critical-alerts` to the entitlements, add `.criticalAlert` to the authorization options in `CallWarningApp.swift`, and set `APNS_CRITICAL=1`.
