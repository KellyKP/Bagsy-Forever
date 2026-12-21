# Changelog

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
