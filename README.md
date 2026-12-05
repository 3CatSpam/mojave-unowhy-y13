# macOS Mojave on the Unowhy Y13

Install macOS Mojave 10.14 on an **Unowhy Y13** (Intel Celeron N4120, UHD Graphics 600) from a USB key, with graphics acceleration, Wi-Fi, keyboard, trackpad, sound and battery set up for you.

> **Status: work in progress, not tested on a blank disk.** The steps below put together what was done by hand to install the author's Y13. Back up anything you care about first: single boot erases the whole internal disk.

## What works

| | |
|---|---|
| Display, Metal and OpenGL acceleration | Yes ([GLKFBPatch](#credits)) |
| Wi-Fi (Intel 3165) | Yes, native Wi-Fi menu (AirportItlwm) |
| Keyboard, trackpad | Yes |
| Battery | Yes |
| Sound | Yes |
| Sleep | **No**: the screen does not wake up. Hibernation is turned off for you. |
| Apps that need AVX | No: the N4120 has no AVX. You get an alert naming the app. |

## What you need

| | |
|---|---|
| Laptop | Unowhy Y13 (Celeron N4120) |
| A Mac, a Linux PC or a Windows PC | Only to build the key |
| USB key | **16 GB** or more (it gets erased) |
| Installer | **macOS Mojave 10.14.0 (build 18A391)** exactly. Later Mojave versions do not work: the graphics patches are made for 10.14.0. |
| macserial | From the [OpenCore 1.0.8 release](https://github.com/acidanthera/OpenCorePkg/releases/tag/1.0.8), folder `Utilities/macserial`: copy `macserial` (Mac), `macserial.linux` (Linux) or `macserial.exe` (Windows) into `tools/`. It makes a unique serial number for your install. |

This repository contains **no Apple software**: you bring the installer.

- **On a Mac** you need `Install macOS Mojave.app` (10.14.0).
- **On Linux or Windows** you need three files from inside that app, folder `Contents/SharedSupport`: `InstallESD.dmg`, `BaseSystem.dmg` and `BaseSystem.chunklist`. If you have the app as a `.dmg`, open it with [7-Zip](https://www.7-zip.org/) (Windows) or `7z` (Linux, package `p7zip-full`) and copy the three files into one folder. The scripts check them against the known 10.14.0 checksums.

## Install

1. **Choose single or dual boot.**
   - **Single boot**: macOS only. The whole internal disk is erased. The Y13 starts straight into macOS (hold **Option** at power-on for the boot menu).
   - **Dual boot**: macOS next to Windows. In Windows, shrink your partition (Disk Management) and create a new partition of **30 GB or more** named **MOJAVE**. The installer erases only that partition. A boot menu lets you pick macOS or Windows.
2. **Build the key.** Download this repository and plug in the key.
   - **Mac**, in Terminal:
     ```bash
     cd path/to/mojave-unowhy-y13
     sudo bash make_key.sh "/Applications/Install macOS Mojave.app"
     ```
   - **Linux** (needs `parted`, `dosfstools`, `python3`; Debian/Ubuntu: `sudo apt install parted dosfstools python3`):
     ```bash
     cd path/to/mojave-unowhy-y13
     sudo bash make_key_linux.sh path/to/folder-with-the-3-files
     ```
   - **Windows 10 or 11** (needs [Python 3](https://www.python.org/downloads/), tick *Add python.exe to PATH*). Open PowerShell **as administrator**:
     ```powershell
     cd path\to\mojave-unowhy-y13
     powershell -ExecutionPolicy Bypass -File .\make_key_windows.ps1 path\to\folder-with-the-3-files
     ```
     Windows can only format FAT32 up to 32 GB: on a bigger key the script uses the first 31 GB, which is enough.

   Each script asks single or dual, lists your USB disks, asks which one, and asks you to type ERASE. About 15 minutes.
3. **Start the Y13 from the key.** Charger plugged in. Power on and press **Esc** to open the BIOS setup, then in the **Save & Exit** tab pick the USB key under **Boot Override** (stock AMI Aptio BIOS). In the OpenCore menu pick **macOS Base System**.
4. **Run the installer.** In Recovery, open **Utilities > Terminal** and type:
   ```bash
   sh /Volumes/Y13MOJAVE/install/install.sh
   ```
   It asks you to type ERASE once, then runs alone for 1 to 2 hours. When it says *Done*, remove the key and restart.
5. **Set up your Mac.** The setup assistant starts (country, keyboard, Wi-Fi, account). The first start takes a few extra minutes while a one-time script finishes the setup.

If something goes wrong, `install/install.log` on the key says which step stopped and why.

## Boot keys

The internal disk starts with GLKBoot, a small launcher that shows a 3-second intro: press **Space** to restart into the BIOS setup, or **C** for the UEFI console (OpenShell). Otherwise OpenCore starts macOS.

## What the installer does

1. Erases the target (whole disk or the MOJAVE partition) as APFS.
2. Extracts the system from your installer (`Core.pkg`) onto it. Apple's own installer cannot run on this laptop, so the system is put in place directly.
3. Restores the package receipt the dyld shared cache needs, then builds the kext cache, the dyld shared cache and the Preboot volume.
4. Copies OpenCore to the internal EFI partition (Windows boot files are kept) and sets macOS as the startup disk.
5. Installs a one-time first-boot script: hibernation off, leftover install files removed.

## Requests and contact

Bug, question, or another Gemini Lake laptop you want supported? Open an issue or contact me: **@3CatSpam**.

If you use this work as the base for another project, please credit **@3CatSpam** and link to this repository.

## Credits

- [acidanthera](https://github.com/acidanthera): OpenCore, Lilu, WhateverGreen, VirtualSMC, AppleALC, RestrictEvents, VoodooPS2.
- [OpenIntelWireless](https://github.com/OpenIntelWireless): AirportItlwm, IntelBluetoothFirmware.
- [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C), [USBToolBox](https://github.com/USBToolBox), [ECEnabler](https://github.com/1Revenger1/ECEnabler).
- GLKFBPatch: the Gemini Lake graphics plugin, in its own repository.

## License

The scripts in this repository: BSD 3-Clause, Copyright (c) 2026, 3CatSpam. Each kext and OpenCore keep their own license (see `EFI/LICENSES`).
