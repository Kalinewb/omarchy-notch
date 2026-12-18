# Notch

A bar for Omarchy that is a black notch hanging from the top centre of the screen, fused to
the edge the way the Dynamic Island grows out of a MacBook's notch. It rests pitch black. Point
at it (or click it) and it opens to show every widget from your bar layout, plus the time and
what is playing.

It replaces `omarchy.bar` as a full `bar` plugin, and hosts the same widgets and panels.

Which Omarchy versions it has been checked against, and what each feature falls back to: [COMPATIBILITY.md](COMPATIBILITY.md).

## Install

From the Omarchy plugin marketplace, or in a terminal:

```sh
omarchy plugin add https://github.com/Kalinewb/omarchy-notch --yes
omarchy plugin enable kalinewb.notch
```

That installs a git checkout, so the notch can update itself (below), and
`omarchy plugin update kalinewb.notch` works too. The notch is one plugin; its seven companions
(the menu, the OSD, the notification toast, and the clipboard, emoji, image and reminders pickers)
come from its own `companion/` folder, and it installs each one only when you switch on the setting
that needs it. Face ID, Profiles, OLED Corners and eGPU install from its Plugins page (below), at the
commits the marketplace verified.

### Updates

When GitHub has a newer notch, the resting notch pops down into a small notice with **Later**
and **Update**. Update installs it in the background and restarts the shell, and the notch then
says "Notch updated" for a few seconds. The notice's buttons (and those of a finished plugin job's
notice) ignore a press in the first half second after it pops down, so a click meant for the notch
never starts an update. Later hides that version until a newer one comes out. If
an update fails, the notice shows why until you dismiss it. Opening the notch covers the notice,
and hovering it never opens the notch, so the pointer can reach the buttons.

The notch checks 20 seconds after it starts and every 6 hours after that. A check fetches
origin's HEAD into `.git` and nothing else, so it never reloads plugins. The notch's own row on the
Plugins page shows where things stand (up to date, available, a development install ahead of GitHub,
local edits, offline) and has Check now. Settings → Advanced → **Check for updates**
(`updateCheck: false`) turns checking off.

The update runs as `bin/notch-update run` in its own `systemd-run --user` unit, because the
update reloads every plugin and destroys the notch that started it. It runs
`omarchy plugin update kalinewb.notch --yes`, decides success from where the checkout ends up
(not from the exit code), and writes its progress to `$XDG_RUNTIME_DIR/kalinewb.notch/update.json`.
Over IPC: `notch update check|now|later|dismiss|status`. `dev/update.sh` tests the lot against
a sandbox git remote.

### Plugins

The Settings header's **Plugins** button (**Plugins · n** when n of them have an update) grows the notch into the Plugins page; it is always there. It lists the plugins the notch installs,
updates and removes, **Face ID** (`kalinewb.face`, once `graveklar.face`), **Profiles**
(`kalinewb.profiles`), **OLED Corners** (`kalinewb.oled-corners`) and **eGPU** (`kalinewb.egpu`),
each at the commit the Omarchy plugin marketplace verified, with what each is doing: not installed, pinned to the
verified version, a verified update ready, newer than the verified version, installed but turned
off, local edits, or installed from somewhere else. Each row has its buttons: Install…, Update to
<version>…, Enable, Open setup, Remove…, Review in terminal. The notch itself is listed too, with
its own update. Up/Down pick a row, Enter presses its main button, Escape closes.

**Pinned, never HEAD.** `plugins/catalogue.json` names each plugin's GitHub URL and the full commit
its marketplace listing verified, and only those four can be installed
(`graveklar.liquid-notifications` and both Face lock clones are refused). The page reads the plugins
folder alone, with no network: a row is "pinned" when the checkout is at that commit, "verified
update ready" when the notch has moved the pin on, and "newer than the verified version" when it
has been moved past it some other way (a global `omarchy plugin update`), which the notch leaves
alone rather than nag or downgrade. So the suite updates when the notch does: a notch update can
bring new pins, and each plugin then moves to its new pin on Update, and never past it.

Install… and Update… never run straight away: the page turns into a card that says what will
happen (the repository and the verified version and commit, or the commits, files and lines an
update brings, whether it closes the plugin's open panel, and for Face ID's 3.0 that it renames it
and restarts the shell). An install clones the repository into a scratch folder outside the
plugins folder, checks the pin out there, reads the manifest at the pin with `git show` (nothing in
the clone is ever run), and hands that folder to `omarchy plugin add` as a local path; an update
fetches the pin, refuses anything but moving forward to it, checks it out and validates it. A pin
whose manifest isn't the plugin, or is a bar, is refused before the plugins folder is touched, and
what lands is verified again (a folder that fails is moved aside to
`plugins/.notch-refused.<name>.<ms>`, which Omarchy ignores). A card left open across a notch
update that moved the pin refuses: "The notch was updated while this card was open. Open it
again." Setup and removal of Face ID and Profiles happen in their own panels (Face ID: Settings →
Remove; Profiles: Manage → Uninstall); OLED Corners' own panel (its radius settings) has no uninstall, so its Remove… asks here and
hands it to `omarchy plugin remove`. Nothing here asks for your password.

A job runs as `bin/notch-plugins run` in its own `systemd-run --user` unit, because changing a
plugin reloads every plugin and destroys the notch, usually more than once (the folder move,
upstream's own rescan, the enable), and every rebuilt notch reads the same status. It decides the
outcome from the disk rather than an exit code, and writes its progress to
`$XDG_RUNTIME_DIR/kalinewb.notch/plugins-job.json`. The rebuilt notch re-reads the disk and pops
down a notice: "Face ID installed" (with Open setup, Enable or Restart shell when there is
something to do, otherwise it clears after 5 seconds), or why it failed until you dismiss it. A
stopped job (TERM or INT) stops upstream's whole process group, removes its staging folder and says
so at once. One job runs at a time, never alongside the notch's own update, and never while the
session is locked. Nothing is checked at startup: the page checks when it opens, on Refresh (not
while a job runs), and after a job.

**Face ID's new name.** Face ID was `graveklar.face` and is `kalinewb.face` from 3.0.0. Its old
folder counts as Face ID until the new one exists. An update that brings the new name runs Face's
own `bin/omarchy-face-rename --finish` through Setup (below), inside the notch's snapshot, so Undo
puts the old name back; Face ID's Setup then asks for your password once, to update its system
files. A Face ID installed by its own `./install.sh` is a copy, not a checkout: the notch shows it
as installed from somewhere else and leaves its updates to that script.

**Without the notch** each plugin installs from its own README with `omarchy plugin add <url>`.
That installs the repository's current HEAD, not the commit the marketplace verified.

Over IPC: `notch plugins open|open:<id>|close|status|refresh`. No IPC call installs, updates, enables, sets up
or removes anything. `dev/plugins.sh` tests the lot against sandbox git remotes and a sandbox
plugins folder through these hooks, which a test notch passes on: `NOTCH_PLUGINS_DIR`,
`NOTCH_PLUGINS_OMARCHY`, `NOTCH_PLUGINS_CATALOGUE`, `NOTCH_PLUGINS_SHELL`,
`NOTCH_PLUGINS_TERMINAL`, `NOTCH_PLUGINS_SESSION_LOCKED`, `NOTCH_PLUGINS_SCRATCH` (any of these
without both `NOTCH_PLUGINS_DIR` and `NOTCH_PLUGINS_OMARCHY` refuses every command),
`NOTCH_PLUGINS_STATE_DIR` (only in a sandbox), `NOTCH_PLUGINS_DISCOVER_MS`, `NOTCH_PLUGINS_DONE_MS`,
`NOTCH_PLUGINS_DETACH` and `NOTCH_PLUGINS_RESTART`. A sandboxed update that finishes a rename also
needs `NOTCH_SETUP_SANDBOX`, and runs Setup as a test, so Setup's own guard holds too. A test notch
never checks or acts unless `NOTCH_FORCE_PLUGINS=1` and the sandbox hooks are set.

**Developing:** commit in this repo, then run `./install.sh`. It fast-forwards the live
checkout to your committed HEAD and restarts the shell, without changing where the checkout
pulls from; push when the change is ready. It refuses while there are uncommitted changes, which
would otherwise silently not be installed. `./install.sh --no-enable` leaves the active bar alone.
`./install.sh --swap-to-git` turns an old copied install into a checkout once, and moves the copy
to `~/.local/state/kalinewb.notch/backups/` first.

Go back to another bar with `omarchy plugin enable omarchy.bar` (or your own clone).

### Needs attention

A quiet page for the rare day something stops the notch working. Settings shows **2 need
attention** (or **1 needs attention**) in its header only while that is true; at zero there is no
button, and Settings → Advanced → **Check for problems** (state *None* or the count) is the door
when you want to look anyway. `omarchy-shell notch view setup` opens the page directly.

The notch checks 20 seconds after it starts, every 6 hours, and when Settings opens. It never pushes
anything: no pop-up, no glow. On a healthy machine the page is one calm line, *Everything is
working.* When something needs you, a row is a title, one line and one button: *Some menu keys
ignore the menu switch* **Move keys**, *Face ID needs one more step* **Finish setup**, *The notch
menu didn't start* **Try again**. If the check itself fails the page says *Couldn't check* with
**Try again**, never *Everything is working*.

**Nothing is done behind your back, and nothing is lost.** One press does a fix; only one that
restarts the bar asks first. Before it changes a file the file is copied into
`~/.local/state/kalinewb.notch/setup/snapshots/`, and **Earlier fixes** at the bottom of the page
(shown only once there is one) puts it back with **Undo**. An undo of a file you have edited since
asks first. Whether a fix worked is decided by checking again and hashing the files, never by a
command's exit status: a fix that doesn't take is rolled back by itself.

The notch tidies its own litter without a row (a snapshot stays under Earlier fixes): settings that
name plugins that are gone, leftover keybinds, a bar item whose plugin was removed, and its own
plugin backups older than 30 days. If "Notch only" is on and nothing answers on the notification
bus (`org.freedesktop.Notifications`), it switches back to Omarchy's own pop-ups by itself. The
developer's view is in a terminal only:

```sh
~/.config/omarchy/plugins/kalinewb.notch/bin/notch-setup detect          # what the page lists
~/.config/omarchy/plugins/kalinewb.notch/bin/notch-setup detect --all    # every point and state
~/.config/omarchy/plugins/kalinewb.notch/bin/notch-setup fix <point>
~/.config/omarchy/plugins/kalinewb.notch/bin/notch-setup snapshots
~/.config/omarchy/plugins/kalinewb.notch/bin/notch-setup restore <snapshot>
```

`detect` only reads. It works out your effective keybinds by loading your Hyprland config with a
recording stand-in for Hyprland's own `hl` table. Setup never runs anything privileged and never
touches a plugin's own setup; the only thing it moves out of the plugins folder is the notch's own
old backups. What may appear on the page at all, and what OLED Corners' install should carry, is in
`docs/Needs-attention.md`.

### Share your settings

Settings → Advanced → **Share settings** copies your notch's settings as one line of text (a code,
`notch1.…`) or saves them as `~/notch-config.json`. **Use someone's settings** reads a code, or the
path of a saved file, from the clipboard and shows what it would change, in the panel's own words
(`Corners  8 px → 12 px`), before anything is written. **Apply** takes a Setup snapshot first, writes
once and checks the result; **Undo** puts everything back. Escape, or the notch's back strip, closes
the preview and changes nothing. Both rows appear only where Setup runs, like the Needs attention
button.

What travels: the 50 settings the panel and the notch read, and the order of the bar's widgets. What
never does: plugin settings, paths, and the three that lean on a companion plugin (the menu, the
volume pop-ups, "Notch only"). An import replaces those 50 (a setting the code lacks goes back to
its default), reorders widgets without adding or removing any, caps a value at a safe ceiling and says
so, drops anything it cannot read, and never runs anything it was given. From a terminal:

```sh
~/.config/omarchy/plugins/kalinewb.notch/bin/notch-config export                 # prints the code
~/.config/omarchy/plugins/kalinewb.notch/bin/notch-config export --file x.json
~/.config/omarchy/plugins/kalinewb.notch/bin/notch-config import <code|file|->   # preview; --yes applies
```

### The on-screen display

Omarchy answers a volume key, a brightness key or a media button with a card at
the bottom of the screen. **Volume and brightness** (`replaceOsd`, Settings →
In the notch) puts it in the notch instead: one row — the glyph, a bar and the
readout, or the word — with the notch widening around it and shrinking back. The
glyph and the readout are Omarchy's own (`osd-model.js` is its model, vendored),
so "volume-muted" is the glyph Omarchy picks; the drawing is the notch's, so
there is no card, no theme colour and no accent on the bar.

- **It needs the same kind of one-time set-up as the menu**, and does it itself:
  a small companion plugin (`kalinewb.notch-osd`, the folder in `companion/`).
  Omarchy routes an OSD call to whichever plugin says `clonedFrom: omarchy.osd`;
  the companion's go-between asks the notch first and falls back to Omarchy's own
  card, loaded from `$OMARCHY_PATH`, so nothing is a copy.
- **A key press never does nothing.** The notch answers `shown` or
  `declined:<reason>`, and anything but `shown` shows Omarchy's own card: with a
  panel open (it would cover what you opened), with the bar hidden, or with no
  notch running. Neither display is ever left up under the other.
- **It outranks a peek and yields to a panel.** An OSD answers a key you just
  pressed; a peek is the notch volunteering something.
- **To undo:** turn the switch off, or `omarchy plugin disable kalinewb.notch-osd`
  from a terminal, which puts `omarchy.osd` back exactly.
- Over IPC: `notch osd '<payload>'` takes Omarchy's own payload
  (`{icon, message, value, max, progressText, duration}`) and answers `shown` or
  why not; `notch osdClose` takes it down. `dev/osd.sh` tests the lot, with the
  notch and the companion laid out the way the plugins folder is.

### Notifications

With **Notifications** (Settings → In the notch) on **Notch + toast** (the default), a toast also
shows in the notch: its glyph and summary on the resting row, the body wrapped underneath.
**Notch only** (`suppressNativeToast`) makes the notch the only place it shows.

- **The same kind of one-time set-up as the OSD**, done by the notch itself: a companion plugin
  (`kalinewb.notch-notifications`) that says `clonedFrom: omarchy.notifications`, so Omarchy loads it
  instead of its own. It runs Omarchy's real `Service.qml`, unchanged, from `$OMARCHY_PATH`, so the
  notification server, Do Not Disturb, history and the `notifications` IPC target are all
  Omarchy's own code. The only thing it changes is whether the toast window is visible. Nothing on
  disk is patched, which is what makes it work on a packaged install, where `$OMARCHY_PATH` belongs
  to root.
- **Omarchy 4.5 or newer.** The notch reads the cards on Omarchy's screen from the one file Omarchy
  keeps them in (`~/.local/state/omarchy/notifications/live.json`), and the companion finds
  Omarchy's toast list and windows by their shape. On an older Omarchy, which wrote one file per
  card, the notch shows nothing and Omarchy's own toast is untouched. If you bring the notch up to
  date by hand (`git pull` in its folder), run `omarchy restart shell` afterwards: Omarchy's live
  plugin reload can keep running the old notch code. The notch's own update does the restart.
- **A notification is never shown nowhere.** Omarchy's toast is back whenever the notch can't show
  it: no notch running, the bar hidden, the notch's notifications off, a toast the notch
  wouldn't show anyway (one restored after a shell restart, or your notification history replayed
  on request), one Omarchy doesn't keep in that file (a card that asks not to be kept; one held
  back by Do Not Disturb never shows at all), a card with a verification code in it (Omarchy keeps
  only a placeholder, and its toast has the button that copies the code), or one the notch hasn't
  drawn yet (in a burst, the fifth waits for a free line, and Omarchy's toast stays until it has
  one). A card Omarchy updates in place, such as a progress message, comes back to the notch with
  its new words.
- **Click it like Omarchy's own.** Left click opens the notification (its default action, or its
  app), right click dismisses it. Both are Omarchy's own calls, not a copy of what they do: through
  the companion, straight into Omarchy's service for that toast; without it, through the
  `notifications` IPC target Omarchy's keybinds use (`invokeLast`, `dismissOne`). Pointing at it does
  not turn the notch into its hover view, and holds its clock while the pointer is on it. A press in
  the first half second after a toast appears on the notch does nothing at all: it was aimed at the
  notch it replaced, and must not open a link you never saw.
- **How long it stays** (Settings → Advanced → **Notification time**): **Until I act**, or 3, 6
  (the default), 10 or 30 seconds; `omarchy-shell notch set notificationSeconds 45` sets any other
  number from 1 to 60. The notch's copy keeps its own time, so it
  outlives Omarchy's own toast when that ends first; one whose toast has ended can still be opened
  (its action runs, or its app is focused) or dismissed.
- **To undo:** pick **Notch + toast** again (Omarchy's toast is back at once), or
  `omarchy plugin disable kalinewb.notch-notifications`, which puts `omarchy.notifications` back
  exactly.

## Remove

```sh
omarchy plugin remove kalinewb.notch
```

brings back `omarchy.bar`. The companions are separate plugins in their own folders: turning their
settings off gives Omarchy's own menu, OSD and toast back, and `omarchy plugin remove
kalinewb.notch-menu` (`-osd`, `-notifications`) removes one for good. Anything installed from the
Plugins page is its own plugin and stays.

## Plugin integrations

Any Omarchy plugin can draw its own panel **inside** the notch. It declares one
line in its manifest (`"surface": { "contract": 1 }`) plus an
`entryPoints.surface` QML file, and the notch does the rest: the panel opens on
the notch's black surface, in its text colours, at its radius, on its motion,
and the plugin's own popup stays shut for as long as the notch is showing it.

The written contract is **[SURFACE-HOSTING.md](SURFACE-HOSTING.md)** — what to declare, the
`surfaceHost` object a plugin is handed, how panels are sized and closed, how to
claim a line in the resting notch, and the rule for switching your own UI off
safely (a surface that exists to *warn* the user never stands down on an answer
that came from outside the shell).

**A plugin doesn't have to know about the notch.** Most Omarchy bar widgets keep
their pop-out panel in a `KeyboardPanel`, and the notch can draw that panel
inside itself without the plugin changing anything: it **opens** the panel, takes
its content, grows to the size the plugin asked its own card for — on the notch's
spring, fading on the notch's timings — and gives it back untouched when it
closes. The plugin's own window never maps: it is held down at the one binding
that maps it, so the plugin's own state is left alone and simply reads open. That
matters, because a panel does its work when it opens — Omarchy's Wifi panel
starts its only scan there, and a panel that was drawn without being opened
showed a list with no networks in it. The keyboard goes to the target the plugin
named, so Escape, the arrow keys and type-to-search work where it lands. When the
notch gives the panel back the plugin is told it closed, and anything it runs
while open stops; when the plugin closes its own panel, the notch's copy goes
down with it. Audio, Bluetooth, Wifi, the
clock, the weather, the power and monitor panels, Profiles, Face ID, Touchpad
Comfortable, Power Manager and System Monitor all work this way today, unmodified.

Settings → Advanced → **Panels** lists both: plugins that declare an integration, and
widgets in your bar whose panel the notch can draw. Each is switched on or off there, and when
something isn't shown the reason is there in words. Switching one off gives that
plugin its own window back at once, with no reload. Nothing is hosted until you
ask for it.

**A hosted panel is drawn in the notch's colours**, which is the one colour the
notch cannot hand it. Everything else the notch draws is given the notch's
colours, but a hosted panel asks Omarchy's `Color` and `Style` itself, so a
theme's accent — or a plugin's own hard-coded blue — painted its toggle buttons,
selected rows and graphs on the notch's black. So the hue is taken out of what it
draws (`shaders/mono.frag`) and comes back as lightness: the more colour a thing
had, the lighter its grey, because in the notch emphasis is carried by lightness
and never by hue. A button filled with its accent reads as filled; anything
already grey — the panel's own surfaces, rules and dim text — does not move at
all. There is no switch for it, the same way there is none for the notch's own
controls not taking the theme's accent. The same panel in its own window keeps
every colour it always had.

```sh
omarchy-shell notch integrations           # every candidate, and why
omarchy-shell notch panel <id> <route>     # open one plugin's panel
omarchy-shell notch hostPanel <widget>     # draw a bar widget's own panel inside the notch
omarchy-shell notch hosting                # what it is holding right now
omarchy-shell notch activities             # the resting-notch queue
omarchy-shell notch quiet on <owner>       # step out of the way; `off <owner>` brings it back as it was
```

`dev/fixtures/platform/plugins/acme.demo` is a complete worked example, and it
is what `dev/platform.sh` tests.

## How it behaves

| State | What you see |
|---|---|
| **At rest** | A black rectangle at the top centre. Empty by default; can show time, date, now playing and battery. |
| **Peek** | A new track, plugging in, unplugging or a low battery shows **that one thing** for a few seconds — the battery on its own when the charger goes in, the track on its own when it changes — not the resting glance with it added. |
| **On hover** | If hover opens the notch (`openWith`), the open view. Otherwise your hover items (time, date, media, battery) next to your hover plugins, in one row; with nothing to show right now (no player, no such widget) the notch stays as it is. Either closes when the pointer leaves. A left press on the time, media or battery readout in the open notch does nothing; a press on the bare notch still closes it. |
| **When open** | What `openAction` says, for every other way of opening it (click, keybind, …). |
| **Settings** | The notch grows down into its settings panel -- the same surface, top edge on the screen edge. |
| **Menu** | The notch grows down into the Omarchy menu, black like the rest of the notch. See [Omarchy menu](#omarchy-menu). |
| **Hidden** | `omarchy-toggle-bar` slides it up into the edge; with `autoHide`, it also hides at rest until the pointer reaches for it. |

The open notch is one row at the resting height: it only widens. Only the settings panel and the
menu make it taller. The widget row is the same row for every view, so a single-plugin view shows that
plugin's live widget and never loads a second copy.

### Ways to open it

`openWith`, `settingsWith` and `menuWith` pick the gestures for the notch, the settings and the
Omarchy menu (hover, click, double-click, long press, right-click, long right-click, middle-click,
scroll; the menu takes no hover or scroll). `openKey`, `settingsKey`, `menuKey` and `autoHideKey`
add keybinds for opening the notch, the settings and the menu, and for toggling auto-hide.
Settings → Advanced → **Keybinds** has a **Record** button for `openKey`, `settingsKey`, `autoHideKey`
and `stayOpenKey`: press it, then the combination (Escape cancels). `menuKey` and `stateKey` have no
row: set them with `omarchy-shell notch set menuKey "SUPER + ALT + M"`. Plain letters need SUPER,
CTRL or ALT; F-keys work alone. A gesture belongs to one list at a time
(the settings win, then the menu).

The open keybind works from any state. From the settings or the menu it goes straight to the
open view, or just closes the panel when the open action is that panel. A view opened by a
keybind stays until you press the keybind again (or collapse, quiet or the state key close it); moving
the pointer over the notch and away, using its menu or launching an app from it does not close it. It doesn't rely on Hyprland's click-outside grab, which unrelated focus changes clear.

### The way back

Escape closes the lot, which is what you want when you are done and not
when you went one page too far. So the notch keeps one step of history per page
you opened, and **the strip at the top centre — where the resting notch sits —
goes back one step**. The notch's own pages leave that strip clear (their title
is on the left of that row and their buttons on the right). At rest it is invisible; under the pointer a small
back chevron fades in at its centre and the pointer becomes a hand. It is there on every page of the notch's own: with a step
behind it a press goes back to that page, and at the first page it closes the panel.
In the menu the first press goes up one menu level. It is also there on a hosted panel and an
integration, where a press goes back to wherever it was opened from -- the
settings, the menu, the Plugins page or another panel -- and closes it only when it
was opened from the resting notch or a bar button. A panel with pages of its
own that says so (Face ID does) takes the first presses to go back a page inside
it. Over IPC: `notch back`, which answers `back`, `inside` (a panel
went back a page of its own) or `closed`.

**One way back.** The strip at the top centre is the notch's only back control, and it is the whole
resting-notch footprint (180 by 32 by default): invisible at rest, a small chevron under the pointer, no
pill or box; Esc is its invisible alias. From a plugin's home, back returns to where the panel was opened from: the widgets row
(grown by a key, a click or the pointer), the settings, the Plugins page or another panel; only when there
is nowhere to go back to does it close. The Plugins and Needs-attention pages lost their "‹ Settings"
buttons for it, and the ✕ that closed them: the strip is the way out. Panels keep every control and every title out of the
zone by their own layout, and are not pushed down for it (`SURFACE-HOSTING.md` section 15;
`omarchy-shell notch backZone` lists any that are in it).

**Close it here, open it here** (`stateKey`; no row in Settings, set it with
`omarchy-shell notch set stateKey "SUPER + ALT + S"`) shuts the
notch where it stands and opens it where it stood — the same page, the same
view. It is for working on a panel: testing a change means shutting the notch
and opening it again, and without it that is the walk back in through the menus
every time. Over IPC: `notch state`, which answers `stashed`, `restored` or
`nothing to restore`.

**Quiet** is how another plugin asks the notch to step out of the way for a moment. Face ID's
scan card and Test card are drawn over the top centre of the screen, so while one is up the notch
hides, and when it goes the notch comes back to what it was showing: the same page, the same way back
to it, a view opened by a click or a key. It is `omarchy-shell notch quiet on|off <owner>` (and
`status`), or `surfaceHost.quiet(true|false)` from an integration, and it is only ever a lease: it
lapses 35 s after the last `on`, is cut off at 120 s whatever the requester does, and goes with the plugin
that asked if that is switched off. Nothing is dropped meanwhile: the space the notch reserves stays, a
notification is drawn by Omarchy's own toast and the notch's copy picks up its time where it stopped.
`SURFACE-HOSTING.md` section 14 has every answer word.

**Keep the notch open** (`stayOpen`, with `stayOpenKey`) keeps the open view up whatever the
pointer does. The settings and the menu still open over it, and it comes back when they close. Keybinds go into the running
Hyprland with `hyprctl eval`, are replaced when changed, and are re-added after every config
reload; nothing is written to your Hyprland config. Hyprland keeps runtime binds across a shell
restart, so every apply reconciles with Hyprland's own bind list (`bin/notch-keybinds`): a bind
already there is left alone, duplicates and stale notch binds are removed, and a key that also
carries a bind of your own is never touched.

## Settings panel

Open the settings with a long right-click (by default) or its keybind. The notch grows into the
panel; click outside, or press Escape to close it. Every change is saved to `shell.json` straight
away. To see the glow without touching the battery, run `omarchy-shell notch simulateBattery charging
64` (or `discharging`, `full`); `omarchy-shell notch simulateBattery auto 0` goes back to the real one.

Over IPC: `quickshell ipc -p $OMARCHY_PATH/shell call notch expand|collapse|toggle|settings|peek|geometry`,
`view widgets|clock|battery|plugin|settings`, `menu <route>`, `windowsToTop true|false|toggle`, and
`simulateBattery charging|discharging|full|auto <percent>`.

## Omarchy menu

The notch has its own copy of Omarchy's menu (`menu/NotchMenu.qml`). When you open it, the notch
grows down into the menu. Same rows, search, submenus, Apps list and actions, and the same size
as Omarchy's menu card. The difference: it's drawn inside the notch in the notch's colour (black
by default), with no window of its own, no scrim over the screen and no border. The notch's top
edge stays on the screen edge. It grows and shrinks with the spring as you move between menus.

- **Open it** with a gesture from `menuWith`, the `menuKey` keybind, `"openAction": "menu"`, or
  `quickshell ipc -p $OMARCHY_PATH/shell call notch menu root`. Instead of `root`, you can pass
  any menu id or alias (`system`, `power-menu`, `appearance.font`). An alias for an action runs it
  directly.
- **Close it** by picking a row, pressing Escape, clicking outside, or using the same trigger or
  call again.
- **Menu** (`replaceMenu`, Settings → In the notch) makes every way into Omarchy's menu open
  the notch's: SUPER + SPACE and the other menu keybinds, `omarchy menu`, the bar's menu button,
  the screen-recording indicator and every picker. Off, they open Omarchy's own window, exactly
  as before. The switch takes effect on the next open, with no restart.
  - It needs a one-time **Set up**, which installs a small companion plugin
    (`kalinewb.notch-menu`, the folder in `companion/`). Omarchy routes menu calls to whichever
    plugin says `clonedFrom: omarchy.menu`; the companion's go-between then asks the notch first
    and falls back to Omarchy's own menu, loaded from `$OMARCHY_PATH`, so nothing is a copy.
    Enabling it swaps the menu button in your bar layout for its identical one, in place.
  - **When the notch can't show it** (the bar is hidden, the notch isn't running or isn't the
    bar), Omarchy's own menu opens instead. A picker is never left hanging: if no menu can take
    it, its caller is released.
  - **To undo:** turn the switch off, or `omarchy plugin disable kalinewb.notch-menu` from a
    terminal, which puts `omarchy.menu` back exactly.
- **Menu entries come from the same files** as Omarchy's menu:
  `$OMARCHY_PATH/default/omarchy/omarchy-menu.jsonc` and your
  `~/.config/omarchy/extensions/omarchy-menu.jsonc`. Both are watched for changes.
- **Pickers** (emoji, keybindings, timezone, sharing) open in the notch when **Menu**
  is on, and in Omarchy's window when it is off.
- **The Apps list** needs an app library. A bar plugin isn't given one, so the menu loads its own
  copy of the shell's `AppLibrary` the first time it opens.

**Keeping up with Omarchy.** `dev/upstream/menu/` holds Omarchy 4.0.5's `Menu.qml` and
`MenuModel.js` exactly as released. `menu/MenuModel.js` is identical to that copy.
`menu/NotchMenu.qml` keeps upstream's structure and names, and its header lists every change. After
an Omarchy update, compare the installed files with the saved copies:

```sh
diff -u dev/upstream/menu/Menu.qml $OMARCHY_PATH/shell/plugins/menu/Menu.qml
diff -u dev/upstream/menu/MenuModel.js $OMARCHY_PATH/shell/plugins/menu/MenuModel.js
```

Port any changes to the fork, then copy the new files into `dev/upstream/menu/`. `dev/menu.sh`
tests the result.

## Plugin contract

Everything the notch shows is a plugin described by one descriptor (`contract.js`): `id`, `kind`,
`label`, `closedView`, `expandedView`, `preferredHeight` (a request; the notch decides),
`priority` (`transient`, `persistent`, `persistent-low`), `groupable` and `hideable`.

- **Built-ins** use reserved ids: `notch.clock`, `notch.date`, `notch.media`, `notch.battery`,
  `notch.settings` and `notch.menu`. Both of the last two have `hideable: false`, and their
  `expandedView` is the settings panel or the menu.
- **Bar widgets** keep the id your layout already uses. An adapter describes every one with
  defaults (`persistent-low`, groupable, hideable, the live widget as its closed view), so a widget
  needs no changes.
- **Opting in:** a widget can expose a `notch` property, a plain object with any of those fields,
  to override the defaults. Invalid values fall back to the default and are reported.
- **Your config doesn't change format:** settings keep short names (`"clock"`) and widget ids;
  short names map to reserved ids only when read.
- **Expanded views:** each one renders through the same host type inside the notch.
- **Hiding:** `hiddenPlugins` has no effect on a plugin that declares `hideable: false`, and the
  picker shows it locked.

`quickshell ipc -p $OMARCHY_PATH/shell call notch contract` prints the registry.
`dev/contract.sh` checks the migration against a baseline recorded before it (synthetic configs plus
your own `shell.json`, kept in the gitignored `dev/baselines/local/`), and checks the contract itself.

## Battery glow

Light falls off below the bottom edge of the notch. It is not a shape and not a blur: every pixel
takes its opacity from its exact distance to the notch's outline, weighted cos²(π·u/2) across the
width: full in the middle, half at a quarter of the width in from each side, nothing at the sides
(`shaders/bottomglow.frag`, curve in `glow.js`). The curve is set relative to the resting notch. With
`glowScale` 1.0 it reaches zero at the resting height (32 px by default):

| Distance from the edge (× reach / 80) | 0–6 | 20 | 50 | 80 and beyond |
|---|---|---|---|---|
| Opacity in the middle | 0.24 | 0.12 | 0.05 | 0 |

So at the default 32 px reach: 0.24 up to 2.4 px, 0.12 at 8 px, 0.05 at 20 px, 0 from 32 px.
Between those points the curve is a monotone cubic Hermite spline, with zero slope at both ends.

An outline style, a diffuse glow around the whole resting notch (`Glow.qml`), is parked: it is not
good enough yet. Every setting draws the glow above, a saved `glowStyle: "outline"` included.
`NOTCH_GLOW_OUTLINE=1` brings the outline back for work on it (`dev/glow.sh`, `dev/glow-fade.sh`).

| State | Colour |
|---|---|
| Charging | amber `#FFB340` |
| Full, on the charger | green `#30D158` |
| Low (≤ 20 %, on battery) | red `#FF453A` |

**When the notch widens or grows** (open, or the settings panel), the glow moves to the bottom of
the notch as it is then, following its live width and corner radius; it
hands over from the resting glow within the first 24 px of growth and comes back at rest.

The glow fades in once over 800 ms (ease-out) and then stays completely still. Charging to full
crossfades the colour over 600 ms. Unplugging fades the glow out over 800 ms, widens the notch to
show the battery, and fades out the charging bolt. The glow has its own click-through window
(`omarchy-notch-glow`) that never resizes.

## Widget reloads

When `shell.json` or a plugin changes on disk, Omarchy reloads the bar. It can hand a third-party
bar a widget catalogue that still refers to the previous load, which leaves widgets empty until
the shell restarts. The notch checks for that 2.5 s after loading and, if any widget is empty,
asks for one plugin rescan, which refreshes the catalogue. It does this at most once every 30 s.
Changes made from the settings panel don't reload the bar.

## Settings

Everything lives under `bar.notch` in `~/.config/omarchy/shell.json`, and every key is optional:

```json
"bar": {
  "id": "kalinewb.notch",
  "notch": {
    "compact": ["clock", "media"],
    "expanded": ["clock", "date", "media"],
    "openWith": ["hover", "click"],
    "hoverItems": ["clock", "media"],
    "hoverPlugins": ["quickshell.spotify"],
    "openAction": "widgets",
    "settingsKey": "SUPER + ALT + N",
    "menuWith": ["middleClick"],
    "color": "#000000",
    "compactWidth": 180,
    "compactHeight": 32,
    "bottomRadius": 10,
    "filletRadius": 10,
    "peekOnTrackChange": true,
    "windowsToTop": false
  },
  "layout": { "left": [], "center": [], "right": [] }
}
```

| Key | Default | Meaning |
|---|---|---|
| `compact` | `[]` | Glance items in the resting notch: `clock`, `date`, `media`, `battery`. Empty keeps it pitch black. |
| `expanded` | `["clock","date","media"]` | Glance items added to the widget row. Leaves out time and date when the layout already has `omarchy.clock`. |
| `openWith` | `["hover","click"]` | Gestures that open the notch: `hover`, `click`, `doubleClick`, `longPress`, `rightClick`, `middleClick`, `scroll`. |
| `settingsWith` | `["longRightClick"]` | Gestures that open the settings, from the same list plus `longRightClick`. |
| `replaceOsd` | `false` | Omarchy's volume, brightness and media overlays show in the notch instead of its card at the bottom of the screen. The notch installs and keeps up to date the small companion plugin this needs by itself; Needs attention reports it if that fails. |
| `replaceMenu` | `false` | Every way into Omarchy's menu opens the notch's menu. The notch installs and keeps up to date the small companion plugin this needs by itself; Needs attention reports it if that fails. |
| `notifications` | `true` | Omarchy's toasts also show in the notch: the glyph and summary on the resting row, the body wrapped underneath it (up to two rows, elided after that), with the notch widening and growing down to fit. Omarchy's own toast still appears too, unless `suppressNativeToast` is on. |
| `notificationStay`, `notificationSeconds` | `false`, `6` | How long the notch's copy of a toast stays: until you act on it (`notificationStay`), or this many seconds, 1 to 60, after it appears. Left click opens it, right click dismisses it. |
| `suppressNativeToast` | `false` | The notch is the only place a toast shows: Omarchy's own is kept off screen by the notifications companion, which the notch installs by itself (see Notifications). Omarchy's toast comes back whenever the notch can't show one. |
| `menuWith` | `[]` | Gestures that open the Omarchy menu inside the notch: `click`, `doubleClick`, `longPress`, `rightClick`, `longRightClick`, `middleClick`. |
| `openKey`, `settingsKey`, `menuKey`, `autoHideKey`, `stateKey` | none | Keybinds, e.g. `"SUPER + N"`, recorded from the settings (`menuKey` and `stateKey` have no row). `stateKey` shuts the notch where it stands and opens it where it stood. |
| `hoverItems`, `hoverPlugins` | `[]`, `[]` | What hovering shows when hover isn't in `openWith`: any of `clock`, `date`, `media`, `battery`, next to any widgets (by id), in one row; nothing happens while none of them has anything to show. With hover in `openWith`, hovering opens the notch instead. |
| `openAction`, `openPlugin` | `"widgets"` | The same, for every other way of opening it. `openAction` can also be `"settings"` or `"menu"`. |
| `hiddenPlugins` | `[]` | Widget ids left out of the open notch's row. They stay loaded and can still be the hover or open plugin. `omarchy.tray` hides the whole system tray. Settings → Advanced → Hidden widgets also lists each icon the tray holds ("Tray · Steam") and hides or shows it by writing the tray widget's own `hidden` list in the layout (`{ "id": "omarchy.tray", "hidden": [...] }`), the list Omarchy's tray manage popup writes, so there is no second list to keep in step; an icon is unpinned when it is hidden. |
| `color` / `foreground` | `#000000` / Apple white | Notch colour, and the colour of text on it. Text is Apple white (`#FFFFFF`, secondary `#EBEBF5` at 60 %) on a dark notch and black on a light one, whatever the theme. Widgets paint with it in the notch, as do the glance, settings, menu, pages, tooltips and any plugin panel the notch is drawing inside itself. Nothing in the notch has a hue: selected, hovered and urgent differ by alpha. That same panel opened in its own window keeps the theme's colours, because there it sits on the theme's background. |
| `compactWidth`, `compactHeight` | `180`, `32` | Resting size, in logical px. The height is also what windows keep clear. |
| `bottomRadius` | `10` | Convex bottom-corner radius, in every state including the settings panel. |
| `filletRadius` | `10` | Concave fillet where the notch meets the screen edge. |
| `hoverDelay`, `collapseDelay` | `60`, `350` | Milliseconds. |
| `updateCheck` | `true` | Check GitHub for a newer notch and pop down a notice when there is one. |
| `peekOnTrackChange`, `peekDuration` | `true`, `3500` | Widen briefly on a new track. |
| `batteryGlow` | `true` | The battery glow. |
| `glowScale` | `1.0` | Glow reach relative to the resting notch's size (0–2.5, at most 80 px). 0 draws no glow. |
| `glowStyle` | `"bottom"` | `"bottom"`: only under the bottom edge, strongest in the middle (0.24 at its brightest). It is the only style drawn: the `"outline"` style is parked, and a saved `"outline"` draws the bottom glow. |
| `chargingColor`, `fullColor`, `lowColor` | `#FFB340`, `#30D158`, `#FF453A` | Glow colours. |
| `lowBattery`, `criticalBattery` | `20`, `10` | Percent thresholds, on battery. |
| `greenAbove` | `100` | Charging at or above this percentage already shows the full colour (green). 100 means only a full battery does. |
| `batteryPeek` | `true` | Widen to show the charge on plug-in, unplug and low battery. |
| `stayOpen`, `stayOpenKey` | `false`, none | Keep the notch open on its open view (the widgets when the open action is a panel). The keybind toggles it. |
| `autoHide` | `false` | The resting notch hides in the screen edge until the pointer reaches the top edge above it (a 3 px strip a little wider than the notch). Peeks, the open notch and the settings still show, over the windows. |
| `windowsToTop` | same as `autoHide` | `false`: windows stay below the resting notch. `true`: windows go all the way to the top edge, under the notch. Follows `autoHide` unless you set it. The space kept clear never changes while you use the notch, so windows don't resize when it opens, peeks, hides or reveals. |

Widgets are still placed with `omarchy bar move` and `omarchy plugin enable/disable`.

## The shape

`Island.qml` builds the shape from three items: the bar and two fillets.

- **The bar**: a plain `Rectangle`. Its top edge is on the screen edge, its top corners are
  square, and its bottom corners have an ordinary convex radius. Nothing is cut out of it.
- **Two fillets**, drawn outside the bar in the angle between each side and the screen edge.
  Each one is an r×r square minus a quarter-disc centred at (−r, r) and (w + r, r) in the
  bar's coordinates. Those arcs are tangent to both the screen edge and the bar's side, so the
  edge curves into the bar with no kink.

A circle tangent to both of those lines has to be centred one radius from each. Put the centre
inside the bar, at (r, r), and the arc lies inside the bar: that is a notch cut out of it. A
positive radius on the top corners makes a floating pill.

While the notch grows out of the edge, both radii scale with its height, so it never passes
through a pill shape. Growth runs on a damped spring (ζ = 0.72, about 3.8 % overshoot): the
height takes 350 ms, and the width starts 50 ms later and takes 300 ms, so both land together.
Shrinking eases out over 240 ms with no overshoot.

`dev/geometry.sh` checks this as numbers. It runs the real `Bar.qml` in a throwaway
Quickshell instance, reads every radius and arc centre over IPC (resting and open), checks the
tangency arithmetic, then renders `Island.qml` offscreen at those sizes and samples the pixels
that separate a fused bar from a pill or a notch.

`dev/glow.sh` does the same for the parked outline glow. It simulates each battery state over IPC and samples
the fade and crossfade with timestamps. Then it renders the glow offscreen, where
`dev/glow_pixels.py` traces the outline, fillets included, as a dense polyline. It measures every
pixel's distance to the outline by brute force and checks each pixel's opacity against the curve.

## Credits

`Bar.qml` and `BarModel.js` start from Omarchy's `omarchy.bar` (MIT), with the full-width
strip replaced by the notch. `menu/` is Omarchy's `omarchy.menu` (MIT), drawn inside the notch. The island shape and spring curve come from Face ID (kalinewb.face).

## Checks

```sh
./dev/check.sh            # QML lint, then every suite
./dev/check.sh keys       # lint, then just the named suites
```

`dev/lint.sh` runs `qmllint` with `qs.*` resolved against the installed Omarchy shell, because a
QML error in a third-party plugin never reaches the journal: the plugin just doesn't appear. It
fails on a non-zero exit or on any warning that means QML won't load or bind (syntax, import,
missing or unresolved types, …) beyond the ones Omarchy's own `Bar.qml` produces. Our `Bar.qml`
is vendored from it, and that allowance is recomputed from the installed file on every run.
Members "not found on type QObject" are expected (`bar` is injected untyped). `install.sh` runs
the lint before installing anything.

Test notches (the suites start throwaway Quickshell instances) ignore Omarchy's `bar-off` toggle
and never touch Hyprland keybinds; only the notch Omarchy's shell hosts does either.
