# Components in EFI/ and their licenses

OpenCore and its drivers (OpenCore.efi, Drivers/, Tools/OpenShell.efi, Resources/): https://github.com/acidanthera/OpenCorePkg, BSD 3-Clause.

| Component | Version | Upstream | License |
|---|---|---|---|
| AirportItlwm | 2.3.0 | https://github.com/OpenIntelWireless/itlwm | see upstream |
| AppleALC | 1.9.8 | https://github.com/acidanthera/AppleALC | see upstream |
| ECEnabler | 1.0.6 | https://github.com/1Revenger1/ECEnabler | see upstream |
| EmeraldSDHC | 0.1.2 | https://github.com/acidanthera/EmeraldSDHC | see upstream |
| GLKFBPatch | 2.3.3 | this project (GeminiLake driver repository) | see upstream |
| IntelBluetoothFirmware | 2.4.0 | https://github.com/OpenIntelWireless/IntelBluetoothFirmware | see upstream |
| IntelBluetoothInjector | 2.4.0 | https://github.com/OpenIntelWireless/IntelBluetoothFirmware | see upstream |
| Lilu | 1.7.2 | https://github.com/acidanthera/Lilu | see upstream |
| RestrictEvents | 1.1.6 | https://github.com/acidanthera/RestrictEvents | see upstream |
| SMCBatteryManager | 1.3.8 | https://github.com/acidanthera/VirtualSMC | see upstream |
| USBToolBox | 1.2.0 | https://github.com/USBToolBox/kext | see upstream |
| UTBDefault | 1.0 | USB map generated with USBToolBox for the Y13 | see upstream |
| VirtualSMC | 1.3.8 | https://github.com/acidanthera/VirtualSMC | see upstream |
| VoodooI2CGLK | 1.0 | this project (Gemini Lake GPIO for VoodooI2C) | see upstream |
| VoodooI2CHID | 1.0 | https://github.com/VoodooI2C/VoodooI2CHID | see upstream |
| VoodooPS2Controller | 2.3.7 | https://github.com/acidanthera/VoodooPS2 | see upstream |
| WhateverGreen | 1.7.1 | https://github.com/acidanthera/WhateverGreen | see upstream |
| VoodooI2C | 2.9.1 | https://github.com/VoodooI2C/VoodooI2C (in Kexts/glk) | see upstream |


AirportItlwm.kext is patched for 10.14.0 (one import renamed, see tools/patch-airportitlwm-1014.py). BOOT/BOOTx64.efi is GLKBoot (tools/glkboot), BOOT/BOOTx64.oc is OpenCore's own BOOTx64.efi.

TO DO before publishing: copy each project's LICENSE file next to its binary and fill the License column.