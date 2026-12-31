# DailyDuel

An unofficial collection of original one-turn Yu-Gi-Oh! puzzles for iOS 17+ and Messages. The five-column field uses original illustrated mascots and spell icons. Rush Recklessly was adapted from a supplied reference. No backend is required.

## Play and compare

Open DailyDuel.xcodeproj, choose DailyDuel and run on iPhone 17. For a device, select your Apple team on the app and extension targets. For a two-person test, install the same build on both devices.

In Messages, open + and choose DailyDuel. Tap Challenge a friend to insert a draft or play first and share your result. Tap a received message to reopen that exact UTC day's board. After both solves, fewer tries wins. Send your result back for the other player to compare. Each result includes only the version, UTC day, board number and try count. The reserved .example URL is an internal payload with no web fallback. Results are self-reported. The extension compares a received score with its own saved first solve. The host and extension have separate storage. Practice boards never affect daily results.

Three boards repeat every three UTC days with fresh scores. Each undo or restart after a move adds a try. Hints are free. All monsters start face-up in Attack Position. Tap an ally then a foe or the direct attack button. Long-press a monster to inspect its artwork and base stats. The larger number is current ATK. Each ally attacks once. A weaker monster falls and its controller loses the ATK difference. Equal ATK destroys both. Normal Spells precede attacks. Rush can also be played between attacks. No summons, chains, responses, damage-step activations, position changes or other phases are simulated.

## Card references

Konami's official database lists ATK and DEF for [Battle Ox](https://www.db.yugioh-card.com/yugiohdb/card_search.action?cid=4032&ope=2&request_locale=en) (1700/1000), [Mystical Elf](https://www.db.yugioh-card.com/yugiohdb/card_search.action?cid=4008&ope=2&request_locale=en) (800/2000), [Vorse Raider](https://www.db.yugioh-card.com/yugiohdb/card_search.action?cid=5004&ope=2&request_locale=en) (1900/1200), [Alexandrite Dragon](https://www.db.yugioh-card.com/yugiohdb/card_search.action?cid=9863&ope=2&request_locale=en) (2000/100) and [Luster Dragon](https://www.db.yugioh-card.com/yugiohdb/card_search.action?cid=5644&ope=2&request_locale=en) (1900/1600).

[Fissure](https://www.db.yugioh-card.com/yugiohdb/card_search.action?cid=4835&ope=2&request_locale=en) removes the weakest opposing attacker by ATK. [Smashing Ground](https://www.db.yugioh-card.com/yugiohdb/card_search.action?cid=5905&ope=2&request_locale=en) removes the opposing monster with the greatest DEF. These boards avoid tied removal choices. [Rush Recklessly](https://www.db.yugioh-card.com/yugiohdb/card_search.action?cid=4905&ope=2&request_locale=en) boosts one face-up monster's ATK by 700 for the turn.

The interface uses [Nunito Sans](https://github.com/google/fonts/tree/main/ofl/nunitosans) under the [SIL Open Font License](Shared/OFL.txt).

## Checks and deployment

Run `bash test.sh` for host-side tests or `bash build.sh` for an unsigned generic simulator build. The Xcode project is checked in. Regenerate with XcodeGen after editing project.yml.

Public GitHub Actions uses standard runners and read-only repository access. Pushes and PRs test the rules, build unsigned, play practice on an available hosted iPhone and export two PNGs and a silent MP4 as the DailyDuel-iPhone artifact for one day. PRs also get SwiftLint annotations. No paid review provider or external storage.

TestFlight is independent of UI tests and disabled by default. It requires an existing Apple Developer membership, registered com.abhi.DailyDuel and com.abhi.DailyDuel.Messages IDs, an App Store Connect iOS app for the host, and a team API key authorized for automatic signing, cloud-managed distribution and upload. Review workflow write access before providing credentials. Configure Actions secrets ASC_KEY_P8 (raw private key), ASC_KEY_ID, ASC_ISSUER_ID and APPLE_TEAM_ID. Set the repository variable TESTFLIGHT_ENABLED to true only after setup. Trusted main pushes then archive and export directly to App Store Connect. No public release, review submission or tester invitations are automated.

The App Store Connect record is named DailyDuel: Turn Puzzles. The on-device name is DailyDuel. A successful upload still requires Apple processing before the build appears in TestFlight.
