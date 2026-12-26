<h1 align="center">Bagsy</h1>

<p align="center"><em>Your bags, organized by bag</em> for <strong>World of Warcraft: Forever</strong>.</p>

Bagsy keeps the game's own bag window: its borders, portrait, title, search box, item buttons
and bag menus. On top of that it adds bag sections, a slide-out bag dock, bag names and
per-bag options, and makes every part of it work with a controller as well as a mouse.

For client 1.60.1 (Interface 16001).

## Features

- **Three layouts:** **By bag** groups items under each physical bag, headed by the bag's icon,
  name and used / total. **By type** sorts them into Quest, Equipment, Consumables, Trade Goods,
  Ammo, Keys, Junk and Other, holding still while your bags are open; fold away any category.
  **Unified** is one big grid.
- **Unify stacks:** several stacks of one item show as a single slot with the total in its
  corner; its tooltip says how many bag spaces they use. Switch it off to rearrange them.
- **Slide-out bag dock:** your equipped bags live in a dock on the window's left edge instead of
  in the item grid. Open it with the backpack tab. The keyring sits on the key plate once a
  character has one. When the window is too short for it, the dock lies along the window's top
  instead, with its tab at the right end. Don't need it? Hide it, and bring it out only when you
  want it.
- **Bag options for each bag:** Assign To, Ignore Clean Up / Sell Junk, Move Up / Move Down,
  Rename, Empty & Unequip. They're styled like the game's own menus and work with a controller.
- **Reorder bags:** swap two bags, contents and all, by drag and drop or Move Up / Move Down. A
  bag's name, assignment and Ignore settings move with it.
- **Empty & Unequip:** take off a bag that still holds items. Bagsy checks your other bags have
  room, moves the items over, then puts the empty bag away. Blizzard's own Unequip on a full bag
  does the same.
- **Bag names:** give any bag position a name, shown on its section header.
- **Quest item badges:** a quest item you're still collecting gets a gold "?" (with Blizzard's
  gold border); one you have enough of gets a green border and a checkmark; one that no quest in
  your log needs any more gets a red border and a red "?". Their tooltips say so. A quest item an objective
  counts shows that progress where the stack number goes: "8/15", green once complete. Ordinary
  items a quest asks you to collect (a reagent, meat, cloth) get the gold and green marks and the
  progress too, and By type lists them under Quest while the quest lasts.
- **Ammo counter:** for Hunters and anyone whose ranged weapon uses ammo, a small on-screen
  badge shaped like an inventory slot: your ammo's icon with the total in the corner, in yellow when low and red when nearly out. Three looks (Slot, Plate or Number). Shift-drag it
  wherever you like; it's made for glancing at during controller play.
- **Quick menu** on the settings cog: layout, Unify stacks, the bag dock and every settings page,
  one press away.
- **Settings per character,** so each character can have its own layout, dock and ammo counter.
- **Padlocks** on locked items, so "Item is locked." always has a visible culprit.
- **Plays nicely with everything:** every icon Blizzard or another addon draws on bag items
  (new-item glow, junk coins, quest marks, upgrade arrows, item levels, search dimming) still
  shows, because the item buttons are Blizzard's own.
- **Safe in combat:** Bagsy never takes over anything the game reserves for its own UI, so
  combat, the controller and Blizzard's menus keep working normally.

## Install

- **CurseForge:** install Bagsy from the CurseForge app.
- **Manually:** download the latest release zip and extract it so you have
  `World of Warcraft\_forever_\Interface\AddOns\Bagsy\Bagsy.toc`.

Combined bags must be on (the default with a controller).

## Controls

| Where | Controller | Mouse |
|---|---|---|
| Item | Blizzard's usual item actions | Blizzard's usual item actions |
| **LB / RB** | Jump to the previous / next bag (By type: category) | |
| **LT** | Open or close the bag dock | |
| **RT** | Jump to the settings cog; again to go back | |
| Section header | Move onto it: its items light up. **A** or **Y**: that bag's options | Right-click: that bag's options. Drag onto another header: swap the two bags |
| Category header (By type) | **A** or **Y**: fold it away or back | Click: same |
| Backpack tab (left edge, or top when the dock lies along the top) | Move onto it, press **A**: open or close the dock | Click: open or close the dock |
| Docked bag | **A**: pick up / place / swap. **X**: Blizzard's collapse. **Y**: Blizzard's bag menu | Drag onto another bag to swap; drag off to unequip. Right-click: the bag's menu |
| Key plate (end of the dock) | The keyring, once the character has one | Same |
| Settings cog (title bar, right) | Move onto it (or **RT**), press **A**: the quick menu | Click: the quick menu |
| Portrait | **Y**: Blizzard's Combined Backpack menu (Clean Up Bags, etc.) | Click: same, plus Show/Hide Bag Dock and Bagsy Settings |
| Title bar | | Drag: move the bag window until it closes; it always opens in the default spot. The menu opens from the portrait only |

Bagsy's own buttons (cog, tab, headers) act only on a fresh press, never just because the
controller cursor landed on them.

## Bag options

Open them from a bag's section header: **A** or **Y** with a controller, right-click with the
mouse.

- **Assign To** and **Ignore** (Clean Up, Sell Junk): the same settings as Blizzard's bag menu.
- **Move Up / Move Down:** swap the bag with its neighbour. Standard bag slots only; the
  backpack, reagent bag and keyring stay put.
- **Rename:** the name shown for this bag. Leave it empty to show the bag's assignment or its
  own name.
- **Empty & Unequip:** moves the bag's items into your other bags, then puts the empty bag in
  your bags. Bagsy first checks there's a free slot for every item (specialty bags like quivers
  only take their own kind) plus one for the bag itself. If there isn't, it tells you how many
  slots to free and moves nothing.

Bag moves aren't possible in combat or during a flight; the game blocks them, and Bagsy says so.

## Settings

Open with the cog's quick menu, `/bagsy`, or (with a mouse) the portrait menu. Settings are
saved per character. The first time you log in, a
welcome screen shows what Bagsy does and offers the main choices; bring it back with
`/bagsy welcome` or the button on the General tab.

Tabs down the left; with a controller, **LB / RB** switch tabs, **A** changes a setting and **B** closes.

- **General:** inventory layout (By bag, By type or Unified), Unify stacks, the portrait count (free, used / total, or
  hidden), and bag names and capacities in headers.
- **Quest Items:** the quest badges (gold "collecting", green "ready to turn in", red "no longer
  needed") and "8/15" progress on items, with a preview of each badge.
- **Bag Dock:** show or hide the dock, free space on docked bags, the slide animation and its speed.
- **Ammo:** show the ammo counter, pick its look, and reset its position.
- **Controller:** LB / RB jumps between sections, LT for the bag dock, RT for the settings cog,
  plus a reminder of the controls.
- **Bags:** rename each bag, see its assignment, and move standard bags up or down.

Key bindings for "Open Bagsy settings" and "Show / hide the bag dock" are under
Options > Keybindings > AddOns > Bagsy.

## Commands

| Command | What it does |
|---|---|
| `/bagsy` | Settings and bag names |
| `/bagsy welcome` | The welcome screen again |
| `/bagsy ammo reset` | Moves the ammo counter back to its default spot |
| `/bagsy locks` | Lists locked items, for when Clean Up says "Item is locked." |
| `/bagsy debug` | Diagnostics. `/bagsy debug on` also reports blocked actions in chat |
| `/bagsy help` | Lists the commands |

## Good to know

- **Keyring:** the game shows the keyring once a character has found a key. Until then the key
  plate is empty, and Bagsy turns off the account-wide keyring setting for that character so
  Blizzard's bag doesn't show an empty keyring.
- **Controller menus:** Bagsy can't add entries to Blizzard's menus when you use a controller,
  because the game would stop the D-pad working in them. That's why Bagsy's options have their
  own window and the settings have their own cog.
- **Headers and the D-pad:** headers sit in the first column, just above their bag's first row.
  Move left to the first column, then up, to reach one.
- **Quest item badges:** Bagsy checks a quest item's name against every quest in your log
  (titles, objectives, descriptions, and items a quest gives you to use). It's green when every
  objective naming it is done, or, for an item a quest only mentions (like one to deliver), when
  that quest is complete. Items that start a quest keep Blizzard's "!" badge. An item for a quest
  you haven't picked up yet shows red, since no quest in your log needs it.
  Ordinary items count when an objective in your log names them exactly ("Crisp Spider Meat:
  2/5"); they never show red.
- **In combat,** the settings and bag-options windows can't open with a controller.

## Reporting a problem

Open an issue with what you did, a screenshot, and the output of `/bagsy debug`. If Clean Up
says "Item is locked.", include `/bagsy locks` too.

---

## Development

### Repository layout

The repository root is the addon: `Bagsy.toc`, the Lua files, `Bindings.xml` and `Media/`.
Clone it straight into `Interface\AddOns\Bagsy` to run it from source.

| Path | What it is |
|---|---|
| `Core.lua` | Saved settings, combat handling, events, slash commands |
| `Bags.lua` | Bag information: counts, names, assignments, icons |
| `Window.lua` | Layout of Blizzard's bag window, settings cog, capacity |
| `WindowMove.lua` | Drag the title bar to move the bag window (until it closes) |
| `Sections.lua` | Bag sections, headers, header drag and drop, unified stacks |
| `Categories.lua` | By type layout: item categories, unify stacks, stack totals |
| `Drawer.lua` | The bag dock and its tab |
| `Navigation.lua` | Controller focus watcher: dock, headers, LB / RB, LT / RT, A / Y on Bagsy's buttons |
| `Unequip.lua` | Empty & Unequip, bag swaps |
| `BagOptions.lua` | Bagsy's menu window: bag options and the cog's quick menu |
| `Locks.lua` | Padlocks on locked items |
| `Ammo.lua` | The on-screen ammo counter |
| `QuestBadges.lua` | Quest item badges (gold "collecting", green "enough", red "no longer needed"), progress counts, tooltip lines |
| `Menus.lua`, `Panel.lua` | Rename dialog, settings panel |
| `ArtData.lua`, `Media/` | Dock, cog and badge art, generated by `art_src/slice_dock.py` |
| `art_src/` | Source art and the slicing script. Not packaged |
| `docs/` | Developer notes. Not packaged |
| `tests/` | Local simulation tests (not in git). Not packaged |

### Releasing on CurseForge

There's no build step. `.pkgmeta` tells CurseForge's packager to zip the repository as a `Bagsy`
folder, leave out `art_src/`, `docs/` and `tests/`, and use `CHANGELOG.md` as the changelog.

1. Connect the GitHub repository to the CurseForge project, under *Source → Repository*, with the
   GitHub webhook CurseForge shows there.
2. Bump `## Version:` in `Bagsy.toc`, add the release to `CHANGELOG.md`, commit, and push a tag
   such as `v1.0.0`. Tags containing `alpha` or `beta` become alpha / beta files.
3. Optional: add `## X-Curse-Project-ID: <your project ID>` to `Bagsy.toc`.

### Regenerating the art

```
python3 art_src/slice_dock.py art_src/dock2ref.png Media
```

This cuts the dock pieces, the cog and the "?" badge from the source images in `art_src/`, pads them to
power-of-two sizes and rewrites `ArtData.lua`. It needs Pillow.

### Taint rules

Bagsy works inside Blizzard's protected controller UI, so it follows a few hard rules:

- Never write fields onto Blizzard frames or tables, and never show or hide Blizzard frames from
  addon code.
- Hook Blizzard code only with `hooksecurefunc` post-hooks.
- Call SmartNavigation only through its public setters, and only out of combat.
- Never add entries to Blizzard menus, and never give Bagsy buttons OnEnter / OnLeave scripts
  that the controller's selection code would run.

`docs/DISCOVERY.md` has the original investigation of Forever's bag and controller code (from
early development; the README is current where they differ).

## License

MIT. See [LICENSE](LICENSE).
