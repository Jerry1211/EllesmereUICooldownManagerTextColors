# EllesmereUI Cooldown Manager Text Colors

A small companion addon for **EllesmereUI Cooldown Manager** that adds independent text-color controls to Tracking Bars.

## Features

- Set separate colors for **Name**, **Duration**, and **Stacks** text.
- Configure each Tracking Bar independently.
- Preserve settings across profiles and character specializations through EllesmereUI's existing configuration data.
- Update live bars and the options preview immediately.
- Avoid modifying the original EllesmereUI or Cooldown Manager files.
- Defer automatically to native text-color controls if the base addon adds them in a future release.

## Requirements

- World of Warcraft Retail
- [EllesmereUI Cooldown Manager](https://www.curseforge.com/wow/addons/ellesmereui-cooldown-manager)

The required addon must be installed and enabled for this companion addon to load.

## Installation

1. Place the `EllesmereUICooldownManagerTextColors` folder in:

   ```text
   World of Warcraft/_retail_/Interface/AddOns/
   ```

2. Confirm that both **EllesmereUI Cooldown Manager** and **EllesmereUI Cooldown Manager Text Colors** are enabled on the AddOns screen.
3. Log in or reload the UI with `/reload`.

## Usage

1. Open the EllesmereUI Cooldown Manager settings.
2. Navigate to **Tracking Bars** and select the bar you want to edit.
3. Open the cog menu for one of the following sections:
   - **Name Text Settings**
   - **Duration Text Settings**
   - **Stacks Text Settings**
4. Use the **Text Color** picker.

The selected color applies to both the preview and the active Tracking Bar. Colors are stored for the currently selected bar in the active EllesmereUI profile and specialization.

## Notes

- The default text color is white with the same opacity used by the base addon.
- This addon does not provide slash commands or a separate settings panel.
- Because it integrates with the Cooldown Manager interface, major changes to the base addon may require an update.

## Version

Current addon version: **1.0.0**

## License

No license has been specified. All rights are reserved by the addon author unless a license is added.
