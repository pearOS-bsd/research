/* A battery and an AC adapter for the macOS VM (no ACPI battery in QEMU's tables), only under Darwin: SMCBatteryManager (VirtualSMC) reads them and macOS shows a battery.
 * 4800 of 5000 mAh full, 80 % charged (3840 mAh), charging on AC. */
DefinitionBlock ("", "SSDT", 2, "PEAROS", "BATT", 0x00001000)
{
    Scope (\_SB)
    {
        Device (ADP1)
        {
            Name (_HID, "ACPI0003")
            Name (_PCL, Package () { \_SB })
            Method (_PSR, 0, NotSerialized) { Return (One) }
            Method (_STA, 0, NotSerialized) { If (_OSI ("Darwin")) { Return (0x0F) } Return (Zero) }
        }
        Device (BAT0)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, One)
            Name (_PCL, Package () { \_SB })
            Method (_STA, 0, NotSerialized) { If (_OSI ("Darwin")) { Return (0x1F) } Return (Zero) }
            Method (_BIF, 0, NotSerialized)
            {
                Return (Package (0x0D) { One, 5000, 4800, One, 11400, 500, 250, One, One, "PEAR-BAT", "0001", "LION", "pearOS" })
            }
            Method (_BST, 0, NotSerialized) { Return (Package (0x04) { 0x02, 1200, 3840, 11400 }) }
        }
    }
}
