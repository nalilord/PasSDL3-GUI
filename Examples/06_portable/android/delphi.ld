/* Keep Delphi 37 ARM64's initializer and finalizer as two read-only
   function pointers. The SDL thread supplies the Java context before
   running either hook. Leave the NDK's own .init_array/.fini_array alone. */
SECTIONS
{
  .data.rel.ro : {
    *(.data.rel.ro .data.rel.ro.*)
    . = ALIGN(8);
    psg_delphi_init = .;
    KEEP (*(.ctors.55534))
    psg_delphi_exit = .;
    KEEP (*(.dtors.55534))
    psg_delphi_end = .;
  }
  ASSERT(psg_delphi_exit - psg_delphi_init == 8, "Missing Delphi initializer")
  ASSERT(psg_delphi_end - psg_delphi_exit == 8, "Missing Delphi finalizer")
}
INSERT BEFORE .fini_array;
