# Call Warning (no keys, no IDs)

Everything goes through the free ntfy.sh relay. No Apple Developer account, no keys, no device IDs.

## Your friend's side (one time, ~1 minute)
1. Install the free app **ntfy** from the App Store (or Android Play Store).
2. Open it, tap +, and type a secret word you both agree on, e.g. `bob-answer-your-calls-9f3`.
3. When iOS asks, tap Allow for notifications and sound. That is the only permission.

## Your side
1. Install `dist/WarningPanel.apk`.
2. Open it, type the admin code `loliwin`.
3. Add a person: a name and the same secret word he subscribed to. Repeat for each friend.
4. Pick a name, type a message, press a level:
   - 1 Soft: normal notification.
   - 2 Loud: high priority.
   - 3 Extreme: urgent, re-sent every 30 s up to 20 times. Press "Stop repeating" to end it.

## Honest limits
- The warning is a normal pop-up notification in the ntfy app. It is NOT a full-screen lock-him-out screen, and there is no "type the phrase to close it". A third-party relay app can't do that.
- Anyone who knows the secret word can send to him, so keep it private and long.
- ntfy.sh is a free public relay; messages pass through it.
