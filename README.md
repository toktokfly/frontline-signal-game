# Frontline Signal

Command infantry and tanks across six campaign sectors or challenge a friend on the same local network.

![Frontline Signal main menu](menu.png)

## Build and play on macOS

Install the Xcode Command Line Tools, then run these commands from the repository root.

```sh
sh build.sh
open "Frontline Signal.app"
```

The script compiles the Swift app, bundles the game and icon, and signs the local build with an ad hoc signature. The game runs without Node.js.

- **Create Room** opens a two-player room. Keep the window open and share the invite link or code with your opponent.
- **Join Room** accepts a code or an invite link. A friend using Chrome can also open the invitation directly and choose **Join Battle**.
- **Single Player** starts or resumes the offline campaign.

To host in a browser, press **Command-B** in the Mac app to open the browser menu. Keep the Mac app running. If Chrome is not your default browser, copy the page URL into Chrome. Both players need access to the same trusted local network. Room traffic uses HTTP. Allow local network access if macOS prompts you.

![Single-player battlefield](preview.png)

## Controls

Deploy troops with the numbered cards. **PUSH** advances everyone in a trench and **1 SQD** advances one squad. Click **HOLD** to let incoming troops bypass a trench. Select barrage or smoke and click the battlefield to target it. Space pauses single-player battles.

## Development

The game, menus, artwork and simulation live in `index.html`. The macOS window and clipboard integration live in `main.swift`. The local room server lives in `Room.swift`.

For automated checks, install Node.js, npm, Python 3 and Google Chrome on a Mac with a graphical session.

```sh
npm ci
npm test
```

The tests build a temporary Mac host, exercise the campaign and check native and Chrome room connections. They open local network listeners and test windows.
