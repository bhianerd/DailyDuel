# DailyDuel

Open DailyDuel.xcodeproj in Xcode. The checked-in project needs no generator or dependencies. The minimum deployment target is iOS 17.

## Play

1. Select the DailyDuel scheme and an iPhone 17 simulator. Run the app for standalone practice.
2. For Messages, open Messages on the same device after installing the app. In a conversation, tap + and find DailyDuel in the app list. For a physical device choose your signing team on both targets and use unique matching bundle IDs.
3. Tap Play challenge or Challenge a friend. Sharing inserts a draft. You decide whether to send. For a two-device test install DailyDuel on both devices.
4. Tap an ally and confirm its attack, or tap Slipstream and choose any monster. Tap the selected ally or cancel the spell to change your mind. Tide Guard intercepts every attack while present. A weaker attacker falls and you lose the difference in power.
5. Reduce the rival from 2,400 LP to zero before running out of attacks. Undo reverses a resolved action. Restart counts another try if there are moves on the board. After winning, share a result from the extension.

## Verification

Run `bash test.sh` for host-side Swift checks. Run `bash build.sh` for an unsigned generic iOS Simulator build of the containing app and embedded extension. Neither script boots a device. If changing target configuration, edit project.yml and run `xcodegen generate`.

## MVP scope

One original puzzle. Practice and Messages each hold their own in-memory board and attempt count. Reopening the puzzle in the same extension instance can resume progress. Ending the process resets it. Messages carry a puzzle identifier and optionally the attempt count. The reserved .example URL is interpreted inside the extension and has no web fallback. Results are self-reported. There is no server, daily rotation, custom app icon or distribution signing.

Before distribution, test compact and expanded presentation, draft insertion, receiver activation from both card types and layout at larger text sizes on devices.
