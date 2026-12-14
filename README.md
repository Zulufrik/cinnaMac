# cinnaMac

This isn't a product or a polished installer — it's a snapshot of how my desktop
looks and behaves (BEWARE IT MAY NOT WORK IN YOUR MACHINE). Most of it is a handful
of config files and helper scripts, plus two Cinnamon applets that fake the macOS
menu bar.


## The menu bar

Cinnamon has no real global menu bar: the focused application's own `File`, `Edit`,
`View` menus cannot be lifted into the panel the way macOS does it. What this repo
does instead is fake it with two small applets.

| Applet | UUID | What you get |
| --- | --- | --- |
| **Mac Menu** | `macapplemenu@zulufrik` | Apple-style system menu: About This Mac, System Settings, App Store, Recent Items, Force Quit, Sleep, Restart, Shut Down, Lock Screen, Log Out |
| **Mac Menu Bar** | `macmenubar@zulufrik` | `App / File / Edit / View / Go / Window / Help`, with the focused application's name in the first slot |

Both are plain Cinnamon applets in JavaScript — no Qt, no webkit, no GNOME Shell
extension. Keeping the honest part: these are native Cinnamon popups, not each
application's real menu model. The bar looks right and the common actions work
(Copy sends `Ctrl+C` to the focused window, Go opens your folders, Quit asks the
application to close), but the items are approximations, not a live menu.

### Install the applets

```bash
git clone https://github.com/Zulufrik/cinnaMac.git
cd cinnaMac
bash install-applets.sh
```

The script copies both applets to `~/.local/share/cinnamon/applets/`, backs up any
previous copy to `~/.local/share/cinnamon-applets-backup/<timestamp>/`, and
restarts Cinnamon. No sudo. Then open **Cinnamon Settings → Applets** and add
**Mac Menu** and **Mac Menu Bar** to the panel.

`bash install-applets.sh --uninstall` removes them again; `--dry-run` shows the
steps without touching anything. `install.sh` calls this script for you; run it
alone if you only want the applets.

### Requirements for the applets

- Cinnamon 6.4 (the only version tested).
- `xdotool` for the keyboard actions (Copy, Paste, Hidden Files, …).
- Optional: `nemo` for Recent Items, `gnome-software` for the App Store.

SF Pro is what makes it look right, and it is **not** bundled here: it is Apple's
font and its licence is yours to respect. The applets follow the panel font and
weight, so any reasonably tight sans-serif works. The Cinnamon theme
(`WhiteSur-Dark-Cinnamon`), the icon theme (`WhiteSur-dark`) and the cursor
(`macOS-Monterey`) are third-party too, and also not bundled.


## LibreOffice

It ships with several UI backends and, left alone, picks one that doesn't match
Cinnamon — the windows end up looking like a different desktop entirely. A tiny
launcher forces the GTK3 backend so it inherits the same theme, icons and fonts
as everything else. A script installs the missing `libreoffice-gtk3` piece and
drops that launcher in place.

## The backup

Next to the visual stuff there's a plain-text copy of my Cinnamon preferences. Two small scripts keep it up to date: one saves the current state, the other
restores it — the restore asks before it overwrites anything, and can show what it
would do first.

Before anything is saved, a few things are quietly stripped out: command history,
the last night-light location, the screensaver greeting, and my home directory
(swapped for a placeholder so my username never shows up in a public repo). It
covers Cinnamon's own settings, but not the per-applet JSON files or any other
part of the system.

## A note on portability

This is a snapshot of one machine, not a template. Cinnamon versions drift, keys
come and go, and third-party extensions and applets have to be installed
separately for any of this to look right. If you're reading this hoping to
reproduce it exactly: good luck, and start with the themes and fonts.

## Keeping it tidy

There's a small read-only audit script that looks for the kind of silent
conflicts that make a single app look out of place — a stale theme name left in
`settings.ini`, a Qt variable fighting another one, a wallpaper pointing at a
file that no longer exists. It only reports; it never changes anything.

## License

MIT — see `LICENSE`.
