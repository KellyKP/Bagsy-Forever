# Changelog

## 1.3.1

### New

- **Click the inventory map to open your bags** (click again to close them). It presses the
  game's own backpack button, so it works in combat too. Shift-drag still moves the map.

## 1.3.0

### New

- **The bank with a controller:** X, the game's own "send it over" button, now moves items both
  ways. On an item, X sends that stack to the other side; hold X for every stack of it. On one of
  your bag headers, X deposits the bag's contents (hold: the bag itself into a free bank bag
  slot); on one of the bank's bag slots it takes the contents out (hold: the bag itself, into an
  empty bag slot of yours); on a By type header it deposits the whole category. Y on a By type
  header opens a menu to fold it or deposit it, bag options get "Deposit this bag", and the cog
  menu gets "Take quest items from the bank" and "Deposit all Trade Goods". Bagsy says what it
  moved and stops when there's no room. Switch it off on the Controller tab.
- **Bank items get Bagsy's marks:** quest badges and progress ("2/5") and padlocks, as in your bags.
- **Clean up the bank without asking** (Controller tab): the bank's Clean Up asks first in a window
  a controller can't reach; this turns that question off (the game's own "Don't show again").
- **Find arrows / Find bullets:** a button on a quiver's or ammo pouch's options, or a click on
  the ammo counter, finds the nearest vendor of your faction selling your ammo. Bagsy pins them
  on the map, the arrow shows on screen and minimap, and chat says where and how far. It knows
  the ammo vendors from the start and learns more as you open vendors. You can also bind it to a
  key or controller button.
- **Low ammo warning:** one message, mid-screen and in chat, when your ammo drops below 100, 200
  or 500 (200 by default; or Off). The counter's yellow and red follow the same amount.
- **Reagent counters:** one bar for your class's reagents, in the ammo counter's look: Mage
  Teleportation and Portal runes, Arcane Powder and Light Feathers; Priest candles and Light
  Feathers; Rogue Flash and Blinding Powder; Shaman Ankhs; Druid Rebirth seeds and Wild Berries /
  Thornroot; Paladin Symbols of Divinity and Kings; Warlock Soul Shards, Infernal Stones and
  Demonic Figurines. A counter appears once you know a spell that needs it, and follows your
  highest rank. Red at none, yellow when low, with a warning when one runs low. Switch each one
  off on the Reagents tab.
- **Restock reagents** (Vendors tab, off by default): at a vendor that sells them, Bagsy buys the
  reagents you use back up to a set amount, only for gold and never more than you can afford, and
  says in chat what it bought and what it cost.
- **Sell junk and repair** at vendors, both off by default (Vendors tab). Opening a vendor sells
  your grey items, then repairs everything, and says what it made and spent. The cog menu has
  "Sell junk" and "Repair all" while a vendor is open, whatever the settings.
- **Keep junk worth more at auction** (on by default): before selling a grey, Bagsy asks your
  auction addon what it's worth and keeps it when it fetches enough more at auction, after the
  auction house's cut: by any amount, or at least 25%, 50% (the default), 100% or 200% more. The
  new **Compatibility** tab has a switch for each auction addon it finds:
  BootyBayBroker, Auctionator, TradeSkillMaster and Auctioneer. Items you lock in BootyBayBroker
  are never sold.
- **Items on your other characters:** item tooltips list who else on this realm has the item,
  under "Your characters", with their race icon and class colour and how many in their bags and
  bank, plus "Your bank" and a total. Each character counts once they've logged in with Bagsy.
  Switch it off on the General tab.
- **Inventory map** (General tab, off by default): little bubbles on screen for every bag space,
  a block per bag in the style of FFXIV's inventory grid, each in its item's quality colour, with
  how many spaces are free and your gold. Hover the gold for the gold on all your characters.
- **Bags nearly full warning** (General tab, off by default): one message when your free space
  drops to 2, 5 or 10, and one when your bags are full. Quivers and profession bags don't count.
- **Edit Mode:** the inventory map, the ammo counter and the reagent bar show up in the game's
  Edit Mode. Drag them to move them, and click them to show or hide them, scale them (50% to
  200%) and set them up: the counters' look, and the map's bag icons, spaces free, gold, dot size
  and text size. Positions are kept per Edit Mode layout. Shift-drag still works too.

### Changed

- Unified stacks no longer say they can't be moved in their tooltip. Instead, picking one up
  shows an alert where the game shows its own errors.
- With a controller, LT (dock) and RT (settings cog) are Bagsy's only while the bags are the one
  window open. With another window open they switch windows, as the game intends.
- The Ammo tab is named for what your character uses: **Ammo**, **Reagents**, or **Ammo &
  Reagents**.
- Settings pages scroll, with the mouse wheel or as the D-pad moves down them.

### Fixed

- With a controller, up / down reaches a section header from any column, not just the first.
- A bag's items glow only while the cursor is on its header or its docked bag, and stop glowing
  once you move away.
- In settings, a long description no longer runs into the next setting.

## 1.2.0

### New

- **By type layout:** a third inventory layout, beside By bag and Unified. Items are sorted into
  Quest, Equipment, Consumables, Trade Goods, Ammo, Keys, Junk and Other, with your empty slots
  at the bottom. The order holds still while your bags are open, so looting never moves things
  under the cursor, and sorts again the next time you open them. Fold a category away from its
  header (click, or A / Y with a controller); LB / RB jump between categories. Item tooltips
  say which bags hold the item.
- **Unify stacks:** several stacks of the same item show as one slot with the total in its
  corner, and its tooltip says how many bag spaces they use. By bag merges within each bag; By
  type and Unified merge across all your bags. On by default; switch it off on the General tab
  or in the cog menu (do that to rearrange those stacks).
- **Cog quick menu:** the settings cog in the title bar now opens a menu: pick the layout, turn
  Unify stacks on or off, show or open the bag dock, or go straight to any settings page.
- **RT jumps to the settings cog** with a controller, and RT again takes you back to where you
  were.
- **LT opens and closes the bag dock** with a controller, with the cursor on the first bag.
- **Hide the bag dock:** "Show the bag dock" on the Bag Dock tab. With it off there's no dock
  and no tab; LT, the cog menu or the dock key binding still bring it out for a moment.
- **Ammo counter looks:** Slot (as before, still the default), Plate (the icon and the full count
  on a dark plate) or Number (a small icon and a big count). Pick one on the Ammo tab, with a
  live preview.
- **Settings per character:** a hunter can have the ammo counter and a mage none. Your current
  settings are copied to each character the first time it logs in, so nothing changes until you
  change it. The welcome screen still shows once per account.
- Every new option can be switched off on its settings tab.

### Changed

- Quest item badges and progress now also cover ordinary items a quest asks you to collect,
  like a reagent or meat ("Crisp Spider Meat: 2/5"), not just items the game marks as quest
  items: a gold border and "?" with the count while you're collecting, green with a checkmark
  once you have enough. In the By type layout they're listed under Quest while the quest is in
  your log.
- The ammo counter now moves with **Shift-drag**, so a stray drag never moves it. This replaces
  the "Lock it in place" setting.

### Fixed

- Bag sections no longer slide up under the search box when another addon adds a line to the bag
  window (BootyBayBroker's bag value under the money, for example).
- When the bag dock lies along the top of the window, its tab now tucks behind the title bar
  instead of drawing over it.
- Bagsy's menus (bag options, the cog menu) and the rename box never go off screen: near an edge
  they open on the side that has room.

## 1.1.1

- When the bag window is too short for the bag dock (a backpack and little else), the dock lies
  along the window's top instead of hanging below it, sliding up from behind the title bar. Its
  tab sits at the right end, clear of the portrait. Taller windows keep the dock on the left.
- Quest item badges no longer mark an item "safe to remove" when its quest names it loosely:
  quest text rarely spells out a delivery item's full name ("A Letter to Grelin Whitebeard" is
  "this letter to Grelin Whitebeard"). A quest that names the item without "A"/"The", or names
  all its distinctive words, now counts.

## 1.1.0

- Quest item badges: a quest item you're still collecting gets a gold "?" next to Blizzard's
  gold border; one you have enough of for your quests gets a green border and a checkmark
  ("Ready to turn in" in its tooltip); one that no quest in your log needs any more gets a red
  border and a "?" ("safe to remove"). Items that start a quest keep Blizzard's "!". On by
  default; turn it off with "Quest item badges" in the settings.
- Quest progress on quest items: where the stack number goes, a quest item an objective counts
  shows that progress, "8/15", in green once complete. Turn it off with "Quest progress on
  items" in the settings.
- Ammo counter: for characters whose ranged weapon uses ammo, a movable on-screen badge shaped
  like an inventory slot: your ammo's icon with the total in the corner (shortened past 999, like
  1.3k, with the exact number in its tooltip). Yellow below 200, red below 50; with no ammo
  equipped, the empty ammo slot and a red 0. Drag it with the mouse; lock it or turn it off in
  the settings; `/bagsy ammo reset` or "Reset position" moves it back.
- Move the bag window by dragging its title bar. The move lasts until the window closes; it
  always opens in Blizzard's default spot. The Combined Backpack menu now opens from the
  portrait circle only, not from anywhere on the title bar.
- New settings window: tabs for General, Quest Items, Bag Dock, Ammo, Controller and Bags;
  switches and segmented choices with a short note under each; previews of the quest badges and
  the ammo counter; and a Bags page to rename bags and move them up or down. With a controller,
  LB / RB switch tabs, and the button hints use the game's own controller icons.
- Welcome screen, shown once (a few seconds after login, never in combat): what Bagsy does,
  and the main choices (layout, quest badges and progress, ammo counter, LB / RB). Bring it
  back with `/bagsy welcome` or "Show the welcome screen" on the settings' General tab.

## 1.0.0

First release.

- Blizzard's Combined Backpack with bag sections (or a unified grid), each headed by the bag's
  icon, name and used / total.
- Slide-out bag dock with its own art, opened with the backpack tab; the keyring sits on the key
  plate once a character has one.
- Bag options per bag (Assign To, Ignore Clean Up / Sell Junk, Move Up / Move Down, Rename,
  Empty & Unequip), styled like the game's menus and usable with a controller.
- Swap bags by drag and drop or Move Up / Down; names and assignments follow the bag.
- Empty & Unequip, also run by Blizzard's own Unequip on a bag that still holds items, with a
  room check first.
- Padlocks on locked items; `/bagsy locks`.
- Settings cog in the title bar; settings panel with bag names; key bindings.
- Full controller support: LB / RB jump between bags, headers and Bagsy's buttons act on A / Y.
