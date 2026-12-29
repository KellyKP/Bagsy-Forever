<p align="center"><img src="docs/bagsy_banner.png" width="560" alt="Bagsy"></p>

<p align="center"><em>Your bags, organized by bag</em>, for <strong>World of Warcraft: Forever</strong>.</p>

Bagsy keeps the game's own bag window (its borders, portrait, title, search box, item buttons
and bag menus) and builds on it: bag sections, a slide-out bag dock, bag names and per-bag
options, the bank, counters for your ammo and reagents, and an inventory map. Every part of it
works with a controller as well as a mouse.

For client 1.60.1 (Interface 16001).

## Features

<a id="bags"></a>
<p align="center"><img src="docs/banner_bags.png" alt="Your bags" width="100%"></p>

- **Three layouts:** **By bag** groups items under each physical bag, headed by the bag's icon,
  name and used / total. **By type** sorts them into Quest, Equipment, Consumables, Trade Goods,
  Ammo, Keys, Junk and Other, holding still while your bags are open; fold away any category.
  **Unified** is one big grid.
- **Unify stacks:** several stacks of one item show as a single slot with the total in its
  corner; its tooltip says how many bag spaces they use. Switch it off to rearrange them.
- **Slide-out bag dock:** your equipped bags live in a dock on the window's left edge instead of
  in the item grid. Open it with the backpack tab. The keyring sits on the key plate once a
  character has one. When the window is too short for it, the dock lies along the window's top.
  Don't need it? Hide it, and bring it out only when you want it.
- **Bag options for each bag:** Assign To, Ignore Clean Up / Sell Junk, Move Up / Move Down,
  Rename, Empty & Unequip, styled like the game's own menus. See [Bag options](#bagoptions).
- **Reorder bags:** swap two bags, contents and all, by drag and drop or Move Up / Move Down.
- **Empty & Unequip:** take off a bag that still holds items. Bagsy checks your other bags have
  room, moves the items over, then puts the empty bag away.
- **Bag names:** give any bag position a name, shown on its section header.
- **Quick menu** on the settings cog: layout, Unify stacks, the bag dock and every settings page,
  one press away; at a vendor, Sell junk and Repair all; at the bank, quest items and deposits.
- **Padlocks** on locked items, so "Item is locked." always has a visible culprit.
- **Settings per character,** so each character can have its own layout, dock and counters.

<a id="controller"></a>
<p align="center"><img src="docs/banner_controller.png" alt="Made for the controller" width="100%"></p>

- **Everything with a gamepad:** sections, headers, the dock, bag options, the settings and the
  bank all work with the D-pad and face buttons. LB / RB jump between bags or categories, LT
  opens the dock and RT jumps to the settings cog. See [Controls](#controls).
- **Fresh presses only:** Bagsy's own buttons act when you press them, never just because the
  cursor landed on them.
- **Plays nicely with the game:** Bagsy never takes over anything the game reserves for its own
  UI, so combat, the controller and Blizzard's menus keep working normally. Every icon Blizzard
  or another addon draws on bag items (new-item glow, junk coins, quest marks, upgrade arrows,
  item levels, search dimming) still shows, because the item buttons are Blizzard's own.

<a id="bank"></a>
<p align="center"><img src="docs/banner_bank.png" alt="The bank" width="100%"></p>

- **X moves items both ways:** on an item, X sends its stack to the other side; hold X for every
  stack of it. On one of your bag headers, X deposits the bag's contents (hold: the bag itself);
  on one of the bank's bag slots it takes the contents out (hold: the bag itself, into an empty
  bag slot of yours); on a By type header it deposits the whole category.
- **Bank menus:** Y on a By type header to fold or deposit it, "Deposit this bag" in bag options,
  and "Take quest items from the bank" and "Deposit all Trade Goods" in the cog menu.
- **Bagsy's marks in the bank:** quest badges, progress and padlocks, as in your bags.
- **Clean up the bank without asking,** since its confirmation window is mouse-only.

<a id="quest"></a>
<p align="center"><img src="docs/banner_quest.png" alt="Quest items" width="100%"></p>

- **Quest item badges:** a quest item you're still collecting gets a gold "?" (with Blizzard's
  gold border); one you have enough of gets a green border and a checkmark; one that no quest in
  your log needs any more gets a red border and a red "?". Their tooltips say so.
- **Progress on items:** a quest item an objective counts shows that progress where the stack
  number goes: "8/15", green once complete.
- **Ordinary items too:** a reagent, meat or cloth a quest asks you to collect gets the gold and
  green marks and the progress, and By type lists it under Quest while the quest lasts.

<a id="counters"></a>
<p align="center"><img src="docs/banner_counters.png" alt="Ammo and reagents" width="100%"></p>

- **Ammo counter:** for anyone whose ranged weapon uses ammo, a small on-screen badge with your
  ammo's icon and total, yellow when low and red when nearly out. Three looks: Slot, Plate or
  Number.
- **Low ammo warning:** one message when you drop below 100, 200 or 500.
- **Find arrows / bullets:** click the counter, use a quiver's or ammo pouch's options, or press
  its key binding. Bagsy pins the nearest vendor of your faction selling your ammo, with the
  arrow on screen and minimap. It starts with the ammo vendors from Wowhead's WoW: Forever data
  and learns more as you open vendors.
- **Reagent counters:** one bar for your class's reagents, in the ammo counter's look: Mage runes,
  Arcane Powder and Light Feathers, Priest candles, Rogue powders, Shaman Ankhs, Druid seeds and
  berries, Paladin symbols, and Warlock Soul Shards, Infernal Stones and Demonic Figurines. Each
  counter appears once you know a spell that needs it, following your highest rank, with a
  warning when one runs low.

<a id="onscreen"></a>
<p align="center"><img src="docs/banner_onscreen.png" alt="On screen" width="100%"></p>

- **Inventory map** (off by default): little bubbles for every bag space, a block per bag in the
  style of FFXIV's inventory grid, each in its item's quality colour, with how many spaces are
  free and your gold. Click it to open your bags; hover the gold for the gold on all your
  characters.
- **Bags nearly full warning** (off by default): one message when your free space drops to 2, 5
  or 10, and one when your bags are full.
- **Edit Mode:** the inventory map, ammo counter and reagent bar show up in the game's Edit Mode.
  Move them, scale them (50% to 200%), switch them or their parts on and off, set the map's dot
  and text sizes, and pick the counters' look. Positions are kept per Edit Mode layout.

<a id="vendors"></a>
<p align="center"><img src="docs/banner_vendors.png" alt="Vendors" width="100%"></p>

- **Sell junk and repair** when a vendor opens (both off by default), with a chat line saying what
  it made and spent.
- **Keep junk worth more at auction:** Bagsy asks your auction addon (BootyBayBroker,
  Auctionator, TradeSkillMaster or Auctioneer) and keeps greys that fetch enough more at auction
  to be worth the trouble: you choose how much (any amount, or 25%, 50%, 100% or 200% more).
  Items locked in BootyBayBroker are never sold.
- **Restock reagents** (off by default): buys the reagents you use back up to a set amount, only
  for gold and never more than you can afford.

<a id="characters"></a>
<p align="center"><img src="docs/banner_characters.png" alt="Your other characters" width="100%"></p>

- **Who has it:** item tooltips list your other characters on this realm who carry the item,
  with race icons and class colours and how many in their bags and bank, plus your own bank and a
  total.
- **Everyone's gold:** hover the gold on the inventory map for each character's gold and the
  realm total.

<a id="install"></a>
<p align="center"><img src="docs/banner_install.png" alt="Install" width="100%"></p>

- **CurseForge:** install Bagsy from the CurseForge app.
- **Manually:** download the latest release zip and extract it so you have
  `World of Warcraft\_forever_\Interface\AddOns\Bagsy\Bagsy.toc`.

Combined bags must be on (the default with a controller).

<a id="controls"></a>
<p align="center"><img src="docs/banner_controls.png" alt="Controls" width="100%"></p>

| Where | Controller | Mouse |
|---|---|---|
| Item | Blizzard's usual item actions | Blizzard's usual item actions |
| **LB / RB** | Jump to the previous / next bag (By type: category) | |
| **LT** | Open or close the bag dock (with only the bags open) | |
| **RT** | Jump to the settings cog; again to go back (with only the bags open) | |
| **X** at the bank | On an item: send its stack across (hold: every stack). On a bag's header: its contents to the bank (hold: the bag itself). On a bank bag slot: its contents to your bags (hold: the bag itself). On a By type header: the category | Right-click an item, as usual |
| Section header | Move onto it: its items light up. **A** or **Y**: that bag's options | Right-click: that bag's options. Drag onto another header: swap the two bags |
| Category header (By type) | **A** or **Y**: fold it away or back. At the bank, **Y**: fold or deposit | Click: fold it away or back |
| Backpack tab (left edge, or top when the dock lies along the top) | Move onto it, press **A**: open or close the dock | Click: open or close the dock |
| Docked bag | **A**: pick up / place / swap. **X**: Blizzard's collapse. **Y**: Blizzard's bag menu | Drag onto another bag to swap; drag off to unequip. Right-click: the bag's menu |
| Key plate (end of the dock) | The keyring, once the character has one | Same |
| Settings cog (title bar, right) | Move onto it (or **RT**), press **A**: the quick menu | Click: the quick menu |
| Portrait | **Y**: Blizzard's Combined Backpack menu (Clean Up Bags, etc.) | Click: same, plus Show/Hide Bag Dock and Bagsy Settings |
| Title bar | | Drag: move the bag window until it closes; it always opens in the default spot |
| Ammo counter | | Click: find the nearest ammo vendor |

With another window open beside the bags, LT and RT switch windows, as the game intends.

<a id="bagoptions"></a>
<p align="center"><img src="docs/banner_bagoptions.png" alt="Bag options" width="100%"></p>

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
- **Deposit this bag** (at the bank): its contents into the bank.
- **Find arrows / Find bullets** (quivers and ammo pouches): the nearest ammo vendor.

Bag moves aren't possible in combat or during a flight; the game blocks them, and Bagsy says so.

<a id="settings"></a>
<p align="center"><img src="docs/banner_settings.png" alt="Settings" width="100%"></p>

Open with the cog's quick menu, `/bagsy`, or (with a mouse) the portrait menu. Settings are
saved per character. The first time you log in, a welcome screen shows what Bagsy does and offers
the main choices; bring it back with `/bagsy welcome` or the button on the General tab.

Tabs down the left; with a controller, **LB / RB** switch tabs, **A** changes a setting and **B**
closes. Long pages scroll.

- **General:** inventory layout (By bag, By type or Unified), Unify stacks, the inventory map, the
  bags nearly full warning, items on other characters, the portrait count, and bag names and
  capacities in headers.
- **Quest Items:** the quest badges and "8/15" progress on items, with a preview of each badge.
- **Bag Dock:** show or hide the dock, free space on docked bags, the slide animation and its speed.
- **Ammo / Reagents** (named for what your character uses): the ammo counter, its look and the
  low ammo warning; the reagent bar, a switch for each counter and the low reagent warning; and
  resetting the counters' positions.
- **Vendors:** sell junk, keep junk worth more at auction (and how much more), repair, and
  restock reagents.
- **Compatibility:** which of your auction addons Bagsy asks for prices, each shown when installed.
- **Controller:** LB / RB jumps between sections, LT for the bag dock, RT for the settings cog,
  X for moving items at the bank, cleaning up the bank without asking, and a reminder of the
  controls.
- **Bags:** rename each bag, see its assignment, and move standard bags up or down.

The on-screen elements are set up in the game's **Edit Mode**: click one there for its settings.
Key bindings for "Open Bagsy settings", "Show / hide the bag dock" and "Find the nearest ammo
vendor" are under Options > Keybindings > AddOns > Bagsy.

<a id="commands"></a>
<p align="center"><img src="docs/banner_commands.png" alt="Commands" width="100%"></p>

| Command | What it does |
|---|---|
| `/bagsy` | Settings and bag names |
| `/bagsy welcome` | The welcome screen again |
| `/bagsy ammo reset` | Moves the counters and the inventory map back to their default spots |
| `/bagsy locks` | Lists locked items, for when Clean Up says "Item is locked." |
| `/bagsy debug` | Diagnostics. `/bagsy debug on` also reports blocked actions in chat |
| `/bagsy help` | Lists the commands |

<a id="goodtoknow"></a>
<p align="center"><img src="docs/banner_goodtoknow.png" alt="Good to know" width="100%"></p>

- **Keyring:** the game shows the keyring once a character has found a key. Until then the key
  plate is empty, and Bagsy turns off the account-wide keyring setting for that character so
  Blizzard's bag doesn't show an empty keyring.
- **Controller menus:** Bagsy can't add entries to Blizzard's menus when you use a controller,
  because the game would stop the D-pad working in them. That's why Bagsy's options have their
  own window and the settings have their own cog.
- **Quest item badges:** Bagsy checks a quest item's name against every quest in your log
  (titles, objectives, descriptions, and items a quest gives you to use). It's green when every
  objective naming it is done, or, for an item a quest only mentions (like one to deliver), when
  that quest is complete. Items that start a quest keep Blizzard's "!" badge. An item for a quest
  you haven't picked up yet shows red, since no quest in your log needs it. Ordinary items count
  when an objective in your log names them exactly ("Crisp Spider Meat: 2/5"); they never show
  red.
- **Items on other characters** count once each character has logged in with Bagsy, and their
  bank once it's been opened.
- **In combat,** the settings and bag-options windows can't open with a controller, and Edit Mode
  changes wait until it ends.

<a id="bug"></a>
<p align="center"><img src="docs/banner_bug.png" alt="Reporting a problem" width="100%"></p>

Open an issue with what you did, a screenshot, and the output of `/bagsy debug`. If Clean Up
says "Item is locked.", include `/bagsy locks` too.

<a id="development"></a>
<p align="center"><img src="docs/banner_development.png" alt="Development" width="100%"></p>

### Repository layout

The repository root is the addon: `Bagsy.toc`, the Lua files, `Bindings.xml`, `Media/` and
`Libs/`. Clone it straight into `Interface\AddOns\Bagsy` to run it from source.

| Path | What it is |
|---|---|
| `Core.lua` | Saved settings, combat handling, events, slash commands |
| `Util.lua` | Small shared helpers: chat lines, warnings, the list of your bags |
| `EditMode.lua` | Bagsy's on-screen elements in Edit Mode: positions per layout, Show, Scale, appearance |
| `Bags.lua` | Bag information: counts, names, assignments, icons |
| `Window.lua` | Layout of Blizzard's bag window, settings cog, capacity |
| `WindowMove.lua` | Drag the title bar to move the bag window (until it closes) |
| `Sections.lua` | Bag sections, headers, header drag and drop, unified stacks |
| `Categories.lua` | By type layout: item categories, unify stacks, stack totals |
| `Drawer.lua` | The bag dock and its tab |
| `Navigation.lua` | Controller focus watcher: dock, headers, LB / RB, LT / RT, X at the bank, A / Y on Bagsy's buttons |
| `Unequip.lua` | Empty & Unequip, bag swaps |
| `BagOptions.lua` | Bagsy's menu window: bag options and the cog's quick menu |
| `Locks.lua` | Padlocks on locked items |
| `QuestBadges.lua` | Quest item badges, progress counts, tooltip lines |
| `Alts.lua` | Items and gold on your other characters |
| `Bank.lua` | The bank: moving items, depositing bags and categories, taking quest items, marks on bank items |
| `Vendor.lua` | Selling junk and repairing at vendors; auction prices from other addons |
| `Ammo.lua` | The on-screen ammo counter and the low ammo warning |
| `AmmoVendors.lua` | Find arrows / bullets: starter vendor spots, learning from vendors, the map pin |
| `Reagents.lua` | The class reagent bar, low reagent warnings and vendor restocking |
| `InvMap.lua` | The inventory map |
| `BagsFull.lua` | The bags nearly full warning |
| `Menus.lua`, `Panel.lua` | Rename dialog, settings panel |
| `Welcome.lua` | The welcome screen |
| `ArtData.lua`, `Media/` | Dock, cog, badge and bubble art |
| `Libs/LibEditMode/` | LibEditMode by p3lim, embedded unmodified (namespaced), under its own license |
| `art_src/` | Source art, fonts and the scripts that make the art. Not packaged |
| `docs/` | The README's banners and developer notes. Not packaged |
| `tests/` | Local simulation tests (not in git). Not packaged |

### Releasing on CurseForge

There's no build step. `.pkgmeta` tells CurseForge's packager to zip the repository as a `Bagsy`
folder, leave out `art_src/`, `docs/` and `tests/`, and use `CHANGELOG.md` as the changelog.

1. Connect the GitHub repository to the CurseForge project, under *Source → Repository*, with the
   GitHub webhook CurseForge shows there.
2. Bump `## Version:` in `Bagsy.toc`, add the release to `CHANGELOG.md`, commit, and push a tag
   such as `v1.3.0`. Tags containing `alpha` or `beta` become alpha / beta files.
3. Optional: add `## X-Curse-Project-ID: <your project ID>` to `Bagsy.toc`.

For the CurseForge description, the same banners come in a smaller size in `docs/cf/`.

### Regenerating the art

Each script needs Pillow; the banners also need `cairocffi`. Run them from the repository root.

| Command | What it makes |
|---|---|
| `python3 art_src/slice_dock.py art_src/dock2ref.png Media` | The dock pieces, the cog and the "?" badge, padded to power-of-two sizes, and `ArtData.lua` |
| `python3 art_src/make_dot.py` | The inventory map's bubble (`Media/Dot.tga`, `Media/DotShine.tga`) |
| `python3 art_src/make_banners.py` | The README's section banners (`docs/banner_*.png`, `docs/cf/`) |

The banners use the Marcellus font (`art_src/fonts`, SIL Open Font License) and game icons
saved in `art_src/icons` (World of Warcraft icons, © Blizzard Entertainment, from Wowhead), so
the script works offline. A banner's icon list names a game icon as `wow:<icon name>`, or one of
the script's own drawn icons for things the game has no icon for.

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

<a id="credits"></a>
<p align="center"><img src="docs/banner_credits.png" alt="Credits" width="100%"></p>

- [LibEditMode](https://github.com/p3lim-wow/LibEditMode) by Adrian L Lange (p3lim), for Edit
  Mode support.
- Ammo vendor locations from [Wowhead's WoW: Forever database](https://www.wowhead.com/forever).
- Banner lettering in [Marcellus](https://fonts.google.com/specimen/Marcellus) by Astigmatic.
- The game icons in the banners are World of Warcraft icons, © Blizzard Entertainment, from
  Wowhead's icon library.

Bagsy is an unofficial fan-made addon, not made or endorsed by Blizzard Entertainment.

<a id="license"></a>
<p align="center"><img src="docs/banner_license.png" alt="License" width="100%"></p>

MIT. See [LICENSE](LICENSE).

Bagsy includes LibEditMode, unmodified, under its own license: see
`Libs/LibEditMode/LICENSE.txt`.
