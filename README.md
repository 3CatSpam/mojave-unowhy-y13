# macOS Mojave sur l'Unowhy Y13 (gen 1)

Installez macOS Mojave 10.14 sur un **Unowhy Y13** (Intel Celeron N4120, UHD Graphics 600) depuis une clé USB, avec accélération graphique, Wi-Fi, clavier, trackpad, son et batterie déjà configurés.

## Ce qui fonctionne

| | |
|---|---|
| Affichage, accélération Metal et OpenGL | Oui ([GLKFBPatch](#crédits)) |
| Wi-Fi (Intel 3165) | Oui, menu Wi-Fi natif (AirportItlwm) |
| Clavier, trackpad | Oui |
| Touches F1 à F12 | Oui, icônes du clavier : luminosité, volume, Mission Control, Ne pas déranger ([voir plus bas](#touches-de-fonction)) |
| Batterie | Oui |
| Son | Oui* |
| Veille | **Non** : l'écran ne se rallume pas. L'hibernation est désactivée pour vous. |
| Apps qui nécessitent AVX | Non : le N4120 n'a pas AVX. |

Le changement de sources audio d'output n'est pas automatique (exemple: vous avez de la musique via vos écouteurs, si vous débranchez vos écouteurs, le son ne sortira pas des hauts parleurs automatiquement. Il faut aller dans les réglages son pour changer l'output)

## Ce qui ne fonctionne pas

- Lecteur d'empreinte digitale
- Microphone

## Navigateur web

La version de Safari de Mojave est trop vieille pour la plupart des sites internets. Je vous conseille d'installer Firefox 115 ESR ou un autre navigateur moderne compatible.

Pour installer directement Firefox, collez ces commandes dans le terminal :

```bash
curl -L -o /tmp/firefox.dmg "https://download.mozilla.org/?product=firefox-esr115-latest-ssl&os=osx&lang=en-US"
hdiutil attach /tmp/firefox.dmg -nobrowse
cp -R "/Volumes/Firefox/Firefox.app" /Applications/
hdiutil detach "/Volumes/Firefox"
```

Pour Youtube, je vous conseille l'extension H264ify.

## Ce dont vous avez besoin

| | |
|---|---|
| Ordinateur portable | Unowhy Y13 (Celeron N4120) |
| Un Mac, un PC Linux ou un PC Windows | Uniquement pour fabriquer la clé |
| Clé USB | **8 Go** ou plus (elle sera effacée) |
| Installateur | **macOS Mojave 10.14.0 (build 18A391)** exactement. Les versions ultérieures de Mojave ne fonctionnent pas : les correctifs graphiques sont conçus pour la 10.14.0. https://archive.org/details/macOS_Mojave (normalement)| 
| macserial | Depuis la [release OpenCore 1.0.8](https://github.com/acidanthera/OpenCorePkg/releases/tag/1.0.8), dossier `Utilities/macserial` : copiez `macserial` (Mac), `macserial.linux` (Linux) ou `macserial.exe` (Windows) dans `tools/`. Il génère un numéro de série unique pour votre installation. |

Ce dépôt ne contient **aucun logiciel Apple** : vous apportez l'installateur.

- **Sur Mac**, il vous faut `Install macOS Mojave.app` (10.14.0).
- **Sous Linux ou Windows**, il vous faut trois fichiers situés dans cette app, dossier `Contents/SharedSupport` : `InstallESD.dmg`, `BaseSystem.dmg` et `BaseSystem.chunklist`. Si vous avez l'app sous forme de `.dmg`, ouvrez-la avec [7-Zip](https://www.7-zip.org/) (Windows) ou `7z` (Linux, paquet `p7zip-full`) et copiez les trois fichiers dans un même dossier. Les scripts les vérifient grâce aux sommes de contrôle connues de la 10.14.0.

## Vous n'avez que le Y13 ?

C'est possible : la clé peut être fabriquée depuis Windows ou Linux **sur le Y13 lui-même**, puis vous démarrez dessus. Mais c'est risqué, parce que vous n'avez alors aucun autre ordinateur pour réparer si l'installation échoue.

- **Fabriquer la clé et démarrer dessus ne touche pas au disque interne.** Les scripts n'effacent que la clé USB (ils refusent tout disque non USB ou de moins de 8 Go).
- **L'installation, elle, efface le disque.** En Single Boot, tout le disque interne est effacé. Si elle échoue en cours de route, Windows n'est plus là et la clé est votre seul outil.
- **Cette installation n'a pas été testée de bout en bout sur une machine neuve.** Elle a été vérifiée uniquement sur le Y13 de l'auteur.

## Avant de commencer :

1. **Sauvegardez vos données** sur un disque externe ou dans le cloud.
2. **Préparez une clé de secours** (clé d'installation de Windows ou d'une distribution Linux), ou sachez où la télécharger, pour pouvoir réinstaller depuis un autre ordinateur si besoin.
3. **Préférez le Dual Boot (au debut)** : seule la partition `MOJAVE` est effacée et Windows reste en place. Vous pourrez ainsi supprimer windows pour regagner de la place.
4. **Gardez la clé macOS telle quelle** tant que macOS n'a pas démarré correctement depuis le disque interne.

## Installation

1. **Choisissez démarrage simple ou double démarrage.**
   - **Single Boot** : macOS uniquement. Tout le disque interne est effacé. Le Y13 démarre directement sur macOS (maintenez **Option** à l'allumage pour afficher le menu de démarrage).
   - **Dual Boot** : macOS à côté de Windows. Dans Windows, réduisez votre partition (Gestion des disques) et créez une nouvelle partition de **30 Go ou plus** nommée **MOJAVE**. L'installateur n'efface que cette partition. Un menu de démarrage permet de choisir macOS ou Windows.
2. **Fabriquez la clé.** Téléchargez ce dépôt et branchez la clé.
   - **Mac**, dans Terminal :
     ```bash
     cd chemin/vers/mojave-unowhy-y13
     sudo bash make_key.sh "/Applications/Install macOS Mojave.app"
     ```
   - **Linux** (nécessite `parted`, `dosfstools`, `python3` ; Debian/Ubuntu : `sudo apt install parted dosfstools python3`) :
     ```bash
     cd chemin/vers/mojave-unowhy-y13
     sudo bash make_key_linux.sh chemin/vers/dossier-des-3-fichiers
     ```
   - **Windows 10 ou 11** (nécessite [Python 3](https://www.python.org/downloads/), cochez *Add python.exe to PATH*). Ouvrez PowerShell **en administrateur** :
     ```powershell
     cd chemin\vers\mojave-unowhy-y13
     powershell -ExecutionPolicy Bypass -File .\make_key_windows.ps1 chemin\vers\dossier-des-3-fichiers
     ```
     Windows ne sait formater en FAT32 que jusqu'à 32 Go : sur une clé plus grande, le script utilise les 31 premiers Go, ce qui suffit.

   Chaque script demande démarrage simple ou double, liste vos disques USB, demande lequel utiliser, puis vous demande de taper ERASE. Environ 15 minutes.
3. **Démarrez le Y13 sur la clé.** Chargeur branché. Allumez et appuyez sur **Échap** pour ouvrir le BIOS, puis dans l'onglet **Save & Exit** choisissez la clé USB sous **Boot Override** (BIOS AMI Aptio d'origine). Pensez aussi à désactiver Secure boot. Si, lorsque vous allumez l'ordinateur, l'écran ne s'allume qu'après avoir tappé une touche, allez dans le bios, onglet Save & Exit, restore to default puis re-désactivez Secure Boot. Dans le menu OpenCore, choisissez **macOS Base System**.
4. **Lancez l'installateur.** Dans la Récupération, ouvrez **Utilitaires > Terminal** et tapez :
   ```bash
   sh /Volumes/Y13MOJAVE/install/install.sh
   ```
   Il vous demande de taper ERASE une fois, puis tourne seul pendant 1 à 2 heures. Quand il affiche *Done*, retirez la clé et redémarrez.
5. **Configurez votre Mac.** L'assistant de configuration démarre (pays, clavier, Wi-Fi, compte). Le premier démarrage prend quelques minutes de plus, le temps qu'un script ponctuel termine la configuration.

En cas de problème, `install/install.log` sur la clé indique quelle étape s'est arrêtée et pourquoi.

## Touches au démarrage

Le disque interne démarre sur GLKBoot, un petit lanceur qui affiche une intro de 3 secondes : appuyez sur **Escape** pour redémarrer dans le BIOS, ou sur **C** pour la console UEFI (OpenShell). Sinon, OpenCore lance macOS.

## Touches de fonction

Les touches affichent leurs icônes sans appuyer sur Fn : **F3/F4** luminosité, **F5/F6** volume, **F7** muet, **F8** Mission Control, **F9** afficher le bureau, **F1** Ne pas déranger, **F2** Préférences Système. **F10, F11 et F12** ne font rien par défaut.

Pour changer l'action d'une touche (F1, F2, F10, F11, F12), copiez `/Library/Y13/fkeys.conf` vers `~/.config/y13-fkeys.conf` et éditez-le : une ligne `F10 = open -a Calculator` suffit, sans redémarrer. Le code source est dans `key/fkeys/`.

## Son

Le haut-parleur (codec Realtek ALC671 sur le contrôleur HDA Gemini Lake) fonctionne grâce à deux morceaux : `EFI/OC/Kexts/GLKHdaMatch.kext` (le pilote Apple refuse l'identifiant PCI 8086:3198, ce kext le traduit en A170) et un démon `org.y13.audio` (`key/audio/`) qui recharge AppleHDA à chaque démarrage pour qu'AppleALC applique sa disposition. Journal : `/Library/Y13/audio.log`. Le micro et le jack n'ont pas été testés.

## Ce que fait l'installateur

1. Efface la cible (disque entier ou partition MOJAVE) en APFS.
2. Extrait le système de votre installateur (`Core.pkg`) dessus. L'installateur d'Apple ne peut pas s'exécuter sur ce portable, le système est donc posé directement.
3. Restaure le reçu de paquet dont a besoin le cache partagé dyld, puis construit le cache des kexts, le cache partagé dyld et le volume Preboot.
4. Copie OpenCore sur la partition EFI interne (les fichiers de démarrage Windows sont conservés) et définit macOS comme disque de démarrage.
5. Installe un script de premier démarrage à usage unique : hibernation désactivée, fichiers d'installation résiduels supprimés, et le réglage des touches de fonction (agents de lancement dans `/Library/LaunchAgents`).

## Demandes et contact

Un bug, une question, ou un autre portable Gemini Lake que vous voudriez voir pris en charge ? Ouvrez une issue ou contactez-moi : **@3CatSpam**.

Si vous utilisez ce travail comme base d'un autre projet, merci de créditer **@3CatSpam** et de mettre un lien vers ce dépôt.

## Crédits

- [acidanthera](https://github.com/acidanthera) : OpenCore, Lilu, WhateverGreen, VirtualSMC, AppleALC, RestrictEvents, VoodooPS2.
- [OpenIntelWireless](https://github.com/OpenIntelWireless) : AirportItlwm, IntelBluetoothFirmware.
- [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C), [USBToolBox](https://github.com/USBToolBox), [ECEnabler](https://github.com/1Revenger1/ECEnabler).
- GLKFBPatch : le plugin graphique Gemini Lake, dans son propre dépôt.

## Licence

Les scripts de ce dépôt : BSD 3-Clause, Copyright (c) 2026, 3CatSpam. Chaque kext et OpenCore gardent leur propre licence (voir `EFI/LICENSES`).
