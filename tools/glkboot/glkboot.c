// GLKBoot.efi : mini lanceur pour le Unowhy Y13 (sans dual boot).
//   - affiche une courte intro (3 s)
//   - [Espace] : redemarre vers le setup du BIOS (OsIndications)
//   - [C]      : lance OpenShell (console UEFI) puis continue
//   - sinon    : lance OpenCore (\EFI\OC\OpenCore.efi) qui boote macOS direct
// A installer comme \EFI\BOOT\BOOTx64.efi sur l'EFI interne ; OpenCore reste
// dans \EFI\OC\ (le chargement de OpenCore.efi fonctionne comme Bootstrap.efi).

typedef unsigned char UINT8;
typedef unsigned short UINT16;
typedef unsigned int UINT32;
typedef unsigned long long UINT64;
typedef UINT64 UINTN;
typedef UINT64 EFI_STATUS;
typedef void *EFI_HANDLE;
typedef UINT16 CHAR16;
#define EFIAPI __attribute__((ms_abi))
#define EFI_ERROR(s) (((long long)(s)) < 0)

typedef struct { UINT32 a; UINT16 b, c; UINT8 d[8]; } EFI_GUID;
typedef struct { UINT64 Signature; UINT32 Revision, HeaderSize, CRC32, Reserved; } EFI_TABLE_HEADER;
typedef struct { UINT8 Type, SubType; UINT8 Length[2]; } EFI_DEVICE_PATH;
typedef struct { UINT16 ScanCode; CHAR16 UnicodeChar; } EFI_INPUT_KEY;

typedef struct EFI_SIMPLE_TEXT_INPUT {
  EFI_STATUS (EFIAPI *Reset)(struct EFI_SIMPLE_TEXT_INPUT *, UINT8);
  EFI_STATUS (EFIAPI *ReadKeyStroke)(struct EFI_SIMPLE_TEXT_INPUT *, EFI_INPUT_KEY *);
  void *WaitForKey;
} EFI_SIMPLE_TEXT_INPUT;
typedef struct EFI_SIMPLE_TEXT_OUTPUT {
  EFI_STATUS (EFIAPI *Reset)(struct EFI_SIMPLE_TEXT_OUTPUT *, UINT8);
  EFI_STATUS (EFIAPI *OutputString)(struct EFI_SIMPLE_TEXT_OUTPUT *, CHAR16 *);
  void *TestString, *QueryMode, *SetMode;
  EFI_STATUS (EFIAPI *SetAttribute)(struct EFI_SIMPLE_TEXT_OUTPUT *, UINTN);
  EFI_STATUS (EFIAPI *ClearScreen)(struct EFI_SIMPLE_TEXT_OUTPUT *);
  void *SetCursorPosition;
  EFI_STATUS (EFIAPI *EnableCursor)(struct EFI_SIMPLE_TEXT_OUTPUT *, UINT8);
} EFI_SIMPLE_TEXT_OUTPUT;

typedef struct {
  EFI_TABLE_HEADER Hdr;
  void *RaiseTPL, *RestoreTPL, *AllocatePages, *FreePages, *GetMemoryMap;
  EFI_STATUS (EFIAPI *AllocatePool)(UINT32 Type, UINTN Size, void **Buf);
  EFI_STATUS (EFIAPI *FreePool)(void *);
  void *CreateEvent, *SetTimer, *WaitForEvent, *SignalEvent, *CloseEvent, *CheckEvent;
  void *InstallProtocolInterface, *ReinstallProtocolInterface, *UninstallProtocolInterface;
  EFI_STATUS (EFIAPI *HandleProtocol)(EFI_HANDLE, EFI_GUID *, void **);
  void *Reserved, *RegisterProtocolNotify, *LocateHandle, *LocateDevicePath, *InstallConfigurationTable;
  EFI_STATUS (EFIAPI *LoadImage)(UINT8 BootPolicy, EFI_HANDLE Parent, EFI_DEVICE_PATH *Path, void *Src, UINTN Size, EFI_HANDLE *Image);
  EFI_STATUS (EFIAPI *StartImage)(EFI_HANDLE, UINTN *ExitDataSize, CHAR16 **ExitData);
  void *Exit;
  EFI_STATUS (EFIAPI *UnloadImage)(EFI_HANDLE);
  void *ExitBootServices, *GetNextMonotonicCount;
  EFI_STATUS (EFIAPI *Stall)(UINTN us);
  EFI_STATUS (EFIAPI *SetWatchdogTimer)(UINTN, UINT64, UINTN, CHAR16 *);
} EFI_BOOT_SERVICES;

typedef struct {
  EFI_TABLE_HEADER Hdr;
  void *GetTime, *SetTime, *GetWakeupTime, *SetWakeupTime, *SetVirtualAddressMap, *ConvertPointer;
  EFI_STATUS (EFIAPI *GetVariable)(CHAR16 *, EFI_GUID *, UINT32 *, UINTN *, void *);
  void *GetNextVariableName;
  EFI_STATUS (EFIAPI *SetVariable)(CHAR16 *, EFI_GUID *, UINT32, UINTN, void *);
  void *GetNextHighMonotonicCount;
  void (EFIAPI *ResetSystem)(UINT32 Type, EFI_STATUS Status, UINTN DataSize, void *Data);
} EFI_RUNTIME_SERVICES;

typedef struct {
  EFI_TABLE_HEADER Hdr;
  CHAR16 *FirmwareVendor; UINT32 FirmwareRevision;
  EFI_HANDLE ConsoleInHandle; EFI_SIMPLE_TEXT_INPUT *ConIn;
  EFI_HANDLE ConsoleOutHandle; EFI_SIMPLE_TEXT_OUTPUT *ConOut;
  EFI_HANDLE StandardErrorHandle; EFI_SIMPLE_TEXT_OUTPUT *StdErr;
  EFI_RUNTIME_SERVICES *RuntimeServices; EFI_BOOT_SERVICES *BootServices;
} EFI_SYSTEM_TABLE;

typedef struct { UINT32 Revision; EFI_HANDLE ParentHandle; EFI_SYSTEM_TABLE *SystemTable; EFI_HANDLE DeviceHandle; } EFI_LOADED_IMAGE;

static EFI_GUID gLoadedImage = {0x5B1B31A1, 0x9562, 0x11d2, {0x8E, 0x3F, 0x00, 0xA0, 0xC9, 0x69, 0x72, 0x3B}};
static EFI_GUID gDevicePath = {0x09576E91, 0x6D3F, 0x11D2, {0x8E, 0x39, 0x00, 0xA0, 0xC9, 0x69, 0x72, 0x3B}};
static EFI_GUID gGlobalVar = {0x8BE4DF61, 0x93CA, 0x11d2, {0xAA, 0x0D, 0x00, 0xE0, 0x98, 0x03, 0x2B, 0x8C}};

static EFI_SYSTEM_TABLE *ST;
static EFI_BOOT_SERVICES *BS;

static void say(const char *s) {
  CHAR16 w[200]; int i = 0;
  while (*s && i < 196) { if (*s == '\n') w[i++] = '\r'; w[i++] = (CHAR16)(UINT8)*s++; }
  w[i] = 0; ST->ConOut->OutputString(ST->ConOut, w);
}

static UINTN dp_len(EFI_DEVICE_PATH *p) { return p->Length[0] | (p->Length[1] << 8); }

// charge \EFI\OC\<name> sur le meme volume que nous et le lance
static EFI_STATUS run_file(EFI_HANDLE self, EFI_LOADED_IMAGE *li, const CHAR16 *file) {
  EFI_DEVICE_PATH *vol;
  EFI_STATUS s = BS->HandleProtocol(li->DeviceHandle, &gDevicePath, (void **)&vol);
  if (EFI_ERROR(s)) return s;
  UINTN base = 0; EFI_DEVICE_PATH *n = vol;
  while (!(n->Type == 0x7F && n->SubType == 0xFF)) { base += dp_len(n); n = (EFI_DEVICE_PATH *)((UINT8 *)n + dp_len(n)); }
  UINTN fl = 0; while (file[fl]) fl++;
  UINTN fnode = 4 + (fl + 1) * 2;
  UINT8 *buf; s = BS->AllocatePool(2, base + fnode + 4, (void **)&buf);
  if (EFI_ERROR(s)) return s;
  for (UINTN i = 0; i < base; i++) buf[i] = ((UINT8 *)vol)[i];
  EFI_DEVICE_PATH *f = (EFI_DEVICE_PATH *)(buf + base);
  f->Type = 4; f->SubType = 4; f->Length[0] = fnode & 0xFF; f->Length[1] = fnode >> 8;
  CHAR16 *str = (CHAR16 *)((UINT8 *)f + 4);
  for (UINTN i = 0; i <= fl; i++) str[i] = file[i];
  EFI_DEVICE_PATH *end = (EFI_DEVICE_PATH *)(buf + base + fnode);
  end->Type = 0x7F; end->SubType = 0xFF; end->Length[0] = 4; end->Length[1] = 0;
  EFI_HANDLE img;
  s = BS->LoadImage(0, self, (EFI_DEVICE_PATH *)buf, 0, 0, &img);
  BS->FreePool(buf);
  if (EFI_ERROR(s)) return s;
  return BS->StartImage(img, 0, 0);
}

static void bios_setup(void) {
  UINT64 v = 1;  // EFI_OS_INDICATIONS_BOOT_TO_FW_UI
  ST->RuntimeServices->SetVariable((CHAR16 *)u"OsIndications", &gGlobalVar, 7, sizeof(v), &v);
  say("\nRedemarrage vers le BIOS...\n");
  BS->Stall(400000);
  ST->RuntimeServices->ResetSystem(1 /* warm */, 0, 0, 0);
}

EFI_STATUS EFIAPI efi_main(EFI_HANDLE image, EFI_SYSTEM_TABLE *st) {
  ST = st; BS = st->BootServices;
  BS->SetWatchdogTimer(0, 0, 0, 0);
  EFI_LOADED_IMAGE *li;
  if (EFI_ERROR(BS->HandleProtocol(image, &gLoadedImage, (void **)&li))) return 1;

  st->ConOut->EnableCursor(st->ConOut, 0);
  st->ConOut->ClearScreen(st->ConOut);
  st->ConOut->SetAttribute(st->ConOut, 0x0F);
  say("\n\n   Unowhy Y13  -  macOS Mojave\n\n");
  st->ConOut->SetAttribute(st->ConOut, 0x07);
  say("   [Echap] BIOS     [C] console UEFI\n\n   Demarrage");

  int key = 0;
  for (int t = 0; t < 100 && !key; t++) {           // 100 x 20 ms = 2 s
    EFI_INPUT_KEY k;
    while (!EFI_ERROR(st->ConIn->ReadKeyStroke(st->ConIn, &k))) {
      if (k.UnicodeChar == ' ') key = ' ';
      else if (k.UnicodeChar == 'c' || k.UnicodeChar == 'C') key = 'c';
      else if (k.ScanCode == 0x17) key = ' ';       // Echap
    }
    if (t % 25 == 24) say(".");
    BS->Stall(20000);
  }

  if (key == ' ') bios_setup();
  if (key == 'c') {
    st->ConOut->ClearScreen(st->ConOut);
    say("Console UEFI : tape 'exit' pour continuer le demarrage.\n");
    run_file(image, li, u"\\EFI\\OC\\Tools\\OpenShell.efi");
  }

  st->ConOut->ClearScreen(st->ConOut);
  EFI_STATUS s = run_file(image, li, u"\\EFI\\OC\\OpenCore.efi");
  say("\nEchec du demarrage d'OpenCore.\n");
  (void)s;
  BS->Stall(5000000);
  return s;
}

void *memset(void *d, int c, UINTN n) { UINT8 *p = d; while (n--) *p++ = (UINT8)c; return d; }
void *memcpy(void *d, const void *s, UINTN n) { UINT8 *p = d; const UINT8 *q = s; while (n--) *p++ = *q++; return d; }
