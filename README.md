# BeverageDirector

<p align="center">
  <img width="600" alt="Animation" src="https://github.com/user-attachments/assets/9f873e0b-50e0-4727-8683-f81850b6dbee" />
</p>

<p align="center">
  <img width="600" alt="Screenshot" src="https://github.com/user-attachments/assets/fd5b6e62-b4c5-4bd4-9cd8-a9405f0d8779" />
</p>

A tiny menu bar manager that switches your Mac's menu bar between collapsed and expanded with a single click.

Click the **…** item and the clutter is gone. Click it again and everything is back.

## What it's good for

Menu bars fill up fast: VPNs, clipboard managers, battery tools, sync clients, little utilities you need once a week. Most of the time you only want a handful of them; occasionally you want all of them.

BeverageDirector gives you two states:

- **Collapsed**: only the icons you really need.
- **Expanded**: everything else, too.

Hit **…** to switch between them.

### Why not Bartender, Ice or Thaw?

Classic menu bar managers work by moving or covering other apps' menu bar windows. On current macOS, the system **MenuBarAgent** draws the menu bar itself, and those tricks have become unreliable.

BeverageDirector doesn't fight the system and doesn't try to reorder the icons. It flips the same **System Settings › Menu Bar › Allow in the Menu Bar** switches you could flip by hand, just a whole set at a time and instantly. MenuBarAgent does the actual hiding, so icons appear and disappear exactly as if you had toggled them in System Settings.

### Live Activities

On macOS 27.3 or later, Settings › **Live Activities** decides which ones reach your menu bar:

- **App Protection Override**: choose what shows while an app controls your Mac or monitors its input: the Live Activity, just the small menu bar icon, or nothing. Uncheck single apps to keep only those quiet, and hide new ones automatically. The menu bar icon gets its own row under System Items in the Icons tab, so it can differ between Collapsed and Expanded.
- **Mac apps**: turn off Now Playing, Shortcuts, and others. Takes effect with the app's next Live Activity.
- **iPhone**: turn off all Live Activities from your iPhone, or only those of single apps.

App Protection Override stays the way macOS has it until you change something there.

## Using it

| Action                               | Result                                                                                   |
| ------------------------------------ | ---------------------------------------------------------------------------------------- |
| Left-click **…**                     | Switch between Collapsed and Expanded                                                    |
| Option-click **…**                   | Stay expanded until you click it again, even with **Collapse automatically** on          |
| Your keyboard shortcut               | Switch between Collapsed and Expanded from any app (set it in Settings › General)        |
| Right-click (or Control-click) **…** | Menu with **Settings…**, **About**, **Check for Updates…** and **Quit BeverageDirector** |
