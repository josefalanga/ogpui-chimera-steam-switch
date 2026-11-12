# Chimera Steam Switch

An [OpenGamepadUI](https://github.com/ShadowBlip/OpenGamepadUI) plugin for
ChimeraOS that adds a **Switch to Steam** button to the power menu.
OpenGamepadUI can switch from Steam to its own session, but not back. This
button switches back.

## How it works

- The button only appears when ChimeraOS's session switcher,
  `/usr/lib/os-session-select`, is present.
- It returns to the Steam session ChimeraOS recorded in
  `~/.config/chimeraos-session-return` before OpenGamepadUI started, or to
  `gamescope-session-steam-plus` when there's none. Your autologin setup stays
  as it was.
- It first restarts InputPlumber (`sudo -n systemctl restart inputplumber`, which
  ChimeraOS allows without a password), so Steam gets the gamepad back. Without
  that permission the restart is skipped with a warning, and the switch still
  happens.

## Installation

Put `chimera-steam-switch.zip` in `~/.local/share/opengamepadui/plugins` and
restart OpenGamepadUI.

## Building

Builds need Godot 4.4, the version OpenGamepadUI v0.40.4 runs on. The Makefile
builds against that OpenGamepadUI tag (`OPENGAMEPAD_UI_TAG`):

```bash
make dist  # build dist/chimera-steam-switch.zip
```

## License

MIT
