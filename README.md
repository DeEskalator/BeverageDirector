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

## Using it

| Action | Result |
|---|---|
| Left-click **…** | Switch between Collapsed and Expanded |
| Option-click **…** | Switch to Expanded without **Automatically Collapse** kicking in, so it stays until you click again |
| Right-click (or Control-click) **…** | Menu with **Launch at Login**, **Automatically Collapse**, **Show Hidden Items When Expanded**, **Settings…** and **Quit BeverageDirector** |

### Show Hidden Items When Expanded

On Macs with a notch, macOS tucks menu bar icons that don't fit behind a **»**. With this option on, switching to Expanded also opens that **»** so every icon is visible right away, and switching back to Collapsed closes it again. BeverageDirector presses the **»** for you through Accessibility, so it asks for **Accessibility** access in System Settings › Privacy & Security the first time you turn the option on.

### Settings

The settings window shows both states side by side: **Collapsed** on the left, **Expanded** on the right. Each list contains a checkbox to decide whether that app can put an icon in the menu bar when the state is active
