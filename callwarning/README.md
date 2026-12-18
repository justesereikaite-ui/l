# Call Warning (consent-based, no server)

Your friend installs the iPhone app and allows notifications. You send warnings from the Android "Warning Panel" app straight to Apple's push service. He can delete the app any time.

## Levels
1. Soft: normal notification.
2. Loud: Time Sensitive notification (breaks through Focus). Default alert sound; iOS only allows overriding the silent switch with Apple-approved Critical Alerts.
3. Extreme: Time Sensitive, re-sent every 30 s (max 20) while the Panel app is open. When he opens the iPhone app a full-screen red screen asks for your phrase or `123`. iOS cannot force the app open.

No server means: the Panel cannot see whether he confirmed. Press "Stop repeating" yourself.

## Setup (iPhone side needs a Mac with Xcode and a paid Apple Developer account)
1. Apple Developer portal: App ID with Push Notifications, then an APNs Auth Key (.p8). Note Team ID and Key ID.
2. Set your bundle id in `ios/project.yml`. `cd ios && brew install xcodegen && xcodegen && open CallWarning.xcodeproj`, choose your Team, install on his iPhone.
3. He opens the app, taps Allow, and sends you the "device code" shown in the app.
4. Install `dist/WarningPanel.apk` on your Android phone. Unlock with the admin code `loliwin`, add the friend by name with his device code, enter Team ID, Key ID, Bundle ID and the .p8 contents once (tick Sandbox for Xcode installs), then Save.
5. Type a message and press a level.

Critical Alerts (sound over silent) need an Apple-approved entitlement; not enabled.
