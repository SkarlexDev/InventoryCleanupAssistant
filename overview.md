# Inventory Cleanup Assistant

Inventory Cleanup Assistant helps you review items in your carried bags and manage what is sold to vendors.

## Features

### Inventory review

- Open or hide the inventory window with `/ica`.
- Review eligible items in the **Review**, **Sell**, and **Ignore** lists.
- Poor-quality items are selected for sale by default. Change an item's list at any time; Sell and Ignore rules are saved and remain manageable when the item is not in your bags.
- The inventory and settings windows use SKLib's shared typography and higher-contrast text.
- View the value of one item and the total value of its stack.
- Use **Show 0-value** to include items with no vendor value. This option is on by default and is saved.
- Eligible items in **Sell** are sold automatically when you open a vendor. There is no separate auto-sell switch.

### Settings and support

Open Settings to toggle **Auto-sell**, reset saved Sell and Ignore rules, or join Discord for community support. Poor-quality items are always sold by default. Window positions and saved options are retained.

## Item eligibility

The addon scans carried bags only, not the bank or equipped gear. It excludes quest, locked, lootable, and no-value items, as well as Legendary, Artifact, and Heirloom quality items. Hearthstones are hidden from all lists and cannot be selected for sale. Equippable items in your bags can appear in **Review**. Vendor sales are permanent.

## Getting started

1. Type `/ica` to review your inventory and adjust the Sell and Ignore lists.
2. Visit a vendor to sell eligible items in **Sell**.
3. Open Settings to change inventory behavior.

## Slash commands

| Command | Action |
|---|---|
| `/ica` | Show or hide the inventory window. |
