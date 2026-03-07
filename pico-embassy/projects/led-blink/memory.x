/* Pico 2 (RP2350): 4MB Flash, 520KB RAM
 *
 * Unlike RP2040 (which requires BOOT2 at offset 0), RP2350 bootrom only needs
 * IMAGE_DEF (.start_block) to be within the first 4K of flash.
 * So .vector_table goes first at 0x10000000, and .start_block follows it
 * (see SECTIONS below -- placed via "INSERT AFTER .vector_table").
 *
 * Pico (RP2040): see commented-out section at the bottom.
 */
MEMORY {
    FLASH : ORIGIN = 0x10000000, LENGTH = 4096K
    RAM   : ORIGIN = 0x20000000, LENGTH = 520K
}

SECTIONS {
    /* RP2350 IMAGE_DEF (.start_block) -- must be in first 4K of flash.
     * Placed right after .vector_table so the boot ROM can find it.
     */
    .start_block : ALIGN(4)
    {
        __start_block_addr = .;
        KEEP(*(.start_block));
        KEEP(*(.boot_info));
    } > FLASH
} INSERT AFTER .vector_table;

/* .text starts after .start_block */
_stext = ADDR(.start_block) + SIZEOF(.start_block);

/* Pico (RP2040): 2MB Flash, 264KB RAM
 * Replace the MEMORY block above with:
 *
 * MEMORY {
 *     BOOT2 : ORIGIN = 0x10000000, LENGTH = 0x100
 *     FLASH : ORIGIN = 0x10000100, LENGTH = 2048K - 0x100
 *     RAM   : ORIGIN = 0x20000000, LENGTH = 264K
 * }
 *
 * And remove the SECTIONS block above (RP2040 uses boot2.x instead).
 */
