# Acordado

[Português](README.pt-BR.md)

A macOS menu bar app that keeps your Mac awake, even with the lid closed.

## Why this exists

I leave my Mac working overnight: transcription, translation, video rendering. And I wanted to close the lid and go to bed.

The keep-awake tools I used, like Apple's caffeinate and KeepingYouAwake, hold the Mac awake with the lid open, but once the lid closes it goes to sleep anyway. The only switch that really holds it is `pmset disablesleep`, which needs admin rights. So every night I opened Terminal, typed `sudo pmset -a disablesleep 1`, and the next day I had to remember to set it back to `0`. When I forgot, the Mac went days without sleeping.

So I built Acordado ("awake" in Portuguese): one click in the menu bar, with a deadline so it turns itself off ("until 7:00 tomorrow") and a cutoff if the battery runs low. It asks for your password only once, to install a rule that allows exactly that command and nothing else.

![Acordado panel](preview/panel-light-lid-with-permission.png)

## Modes

- **Keep awake**: same effect as `caffeinate`. It holds an `IOPMAssertion` (`PreventUserIdleSystemSleep`, optionally also display sleep), so it needs no password. Closing the lid still puts the Mac to sleep.
- **Lid closed**: toggles `pmset -a disablesleep 1/0`, which keeps the Mac running with the lid shut. This needs root, so the first time you turn it on the app asks for your administrator password once, to install a minimal sudoers rule (see [Security](#security)). After that, no more password prompts. You can remove the rule at any time with **Remove permission** in the panel, or by hand (below).

Both modes can have a time limit (5 min up to 8 h, "until 07:00", or no limit).

## Automatic shut-off

Acordado turns the modes off on its own when:

- the time limit you chose runs out;
- the battery falls below your threshold (10-90%, default 20%) while unplugged;
- Low Power Mode turns on.

The two protections can be switched off in the panel. You get a notification when something is turned off automatically.

## Requirements

- macOS 14 or later
- Apple Silicon (the build script targets `arm64-apple-macos14.0`; edit `build.sh` for Intel)
- Xcode Command Line Tools (`swiftc`) to build

## Build

```bash
./test.sh                     # unit tests for the pure logic
./build.sh                    # build, sign ad hoc, install to ~/Applications/Acordado.app and open it
NO_INSTALL=1 ./build.sh       # build only, into build-staging/
SIGN_IDENTITY="My Cert" ./build.sh   # sign with a code-signing identity instead of ad hoc
```

The interface is in English by default and also available in Brazilian Portuguese (`Resources/*.lproj/Localizable.strings`); it follows the system language.

## Download

Get `Acordado-1.0.0.dmg` from the [latest release](https://github.com/moisesfernandes2921/acordado/releases/latest), open it and drag Acordado to Applications. Apple Silicon (arm64), macOS 14 or later. The first launch needs the step below.

## Installing an unsigned build

The app is not notarized. If you downloaded a build instead of compiling it, macOS will refuse to open it at first:

1. Try to open Acordado once (it will be blocked).
2. Open **System Settings → Privacy & Security**, scroll to the Security section and click **Open Anyway** next to Acordado.
3. Confirm with your password or Touch ID.

On macOS 15 and later, right-click → Open is no longer enough. Building from source on your own Mac avoids this.

## Security

You should know exactly what this app asks for. The only privileged thing it ever does is install (and remove) one file, `/etc/sudoers.d/acordado`, with this content (here for the user `alice`):

```
alice ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
```

This lets your user run, as root and without a password, exactly two commands: `/usr/bin/pmset -a disablesleep 0` and `/usr/bin/pmset -a disablesleep 1` (absolute path, fixed arguments; sudo matches arguments exactly). Nothing else gains privileges.

How it is installed:

- The user name comes from the current user (`NSUserName()`) and is checked against `[A-Za-z0-9._-]` (1-32 characters, not starting with `-` or `.`). Anything else aborts the install.
- The rule is written to a temporary file created by `mktemp` (mode 0600) while already running as root, checked with `visudo -cf`, and only then copied with `install -m 0440 -o root -g wheel`. The file is owned by `root:wheel` with mode `0440`.
- Elevation goes through the standard macOS administrator prompt (`osascript ... with administrator privileges`). The command has no user-controlled text other than the validated user name.

To remove it, use **Remove permission** in the app, or run:

```bash
sudo rm /etc/sudoers.d/acordado
sudo pmset -a disablesleep 0   # make sure the Mac can sleep again
```

The code that does this is in `src/Tampa.swift` and `src/Logic.swift`, with tests in `tests/main.swift`.

## Using it with the lid closed

A closed MacBook running with `disablesleep` gets warm, because it has less airflow and keeps working. Use it plugged in, on a hard flat surface, and never put the Mac in a bag while it is on. Turn the mode off when you are done (the app also turns it off on low battery or when the time runs out).

## License

[MIT](LICENSE)
