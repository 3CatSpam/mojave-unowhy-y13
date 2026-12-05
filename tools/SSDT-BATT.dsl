/*
 * SSDT-BATT (Unowhy Y13) — 2026-12-04
 * Le firmware rapporte la batterie en mW/mWh (_BIF[0]=0) avec une tension de conception vide (Ones) :
 * SMCBatteryManager ne peut pas convertir -> capacité 34040 « mAh », courant 14004 « mA ».
 * Ici les mêmes champs EC sont rapportés en mAh/mA (_BIF[0]=1) avec la vraie tension B1FV.
 * Requiert les renommages OC : _BIF -> XBIF, _BST -> XBST (une seule occurrence chacun dans le DSDT).
 * Champs 16 bits lus via ECEnabler (pas de découpage en octets nécessaire).
 */
DefinitionBlock ("", "SSDT", 2, "Y13", "BATT", 0x00001000)
{
    External (_SB_.PCI0.SBRG.H_EC, DeviceObj)
    External (_SB_.PCI0.SBRG.H_EC.BAT0, DeviceObj)
    External (_SB_.PCI0.SBRG.H_EC.B1DC, FieldUnitObj)
    External (_SB_.PCI0.SBRG.H_EC.B1FV, FieldUnitObj)
    External (_SB_.PCI0.SBRG.H_EC.B1ST, FieldUnitObj)
    External (_SB_.PCI0.SBRG.H_EC.B1CR, FieldUnitObj)
    External (_SB_.PCI0.SBRG.H_EC.BPCN, FieldUnitObj)

    Scope (_SB.PCI0.SBRG.H_EC.BAT0)
    {
        Method (_BIF, 0, NotSerialized)  // capacités en mAh
        {
            Name (BPKG, Package (0x0D)
            {
                One, Ones, Ones, One, Ones, Zero, Zero, Zero, Zero,
                "Li-ion Battery", "00", "Lion", "Emdoor"
            })
            Local0 = \_SB.PCI0.SBRG.H_EC.B1DC
            BPKG [One] = Local0
            BPKG [0x02] = Local0
            BPKG [0x04] = \_SB.PCI0.SBRG.H_EC.B1FV
            BPKG [0x05] = (Local0 / 0x0A)
            BPKG [0x06] = (Local0 / 0x19)
            BPKG [0x07] = (Local0 / 0x64)
            BPKG [0x08] = (Local0 / 0x64)
            Return (BPKG)
        }

        Method (_BST, 0, NotSerialized)  // courant en mA, restant en mAh
        {
            Name (PKG1, Package (0x04) { Ones, Ones, Ones, Ones })
            PKG1 [Zero] = (\_SB.PCI0.SBRG.H_EC.B1ST & 0x07)
            Local0 = \_SB.PCI0.SBRG.H_EC.B1CR
            If ((Local0 & 0x8000))  // valeur 16 bits signée en décharge
            {
                Local0 = (0x00010000 - Local0)
            }
            PKG1 [One] = Local0
            PKG1 [0x02] = ((\_SB.PCI0.SBRG.H_EC.B1DC * \_SB.PCI0.SBRG.H_EC.BPCN) / 0x64)
            PKG1 [0x03] = \_SB.PCI0.SBRG.H_EC.B1FV
            Return (PKG1)
        }
    }
}
