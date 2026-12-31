"""Phase 8: load the QTIM32 proxy before the main window is created.

The proxy makes the process per-monitor DPI aware.  A window that exists by
then becomes aware too, but its title bar and menu bar keep their 96 DPI size
(measured on a display at 150%).  WinMain's helper ``FUN_0040F100`` creates
the main window first and loads QuickTime (and so the proxy) after it:

    0x0040F165  push esi
    0x0040F166  call 0x0040FAA0      ; GetSystemMetrics, CreateWindowExA
    0x0040F16B  add  esp, 4
    ...
    0x0040F187  call 0x0040FB80      ; QuickTime initialisation

so with the proxy alone the picture is sharp but the frame is too small on
displays scaled above 100%.

This patch points the call at 0x0040F166 to a 16-byte code cave:

    push 0x0043E334                  ; "QTIM32.DLL", the game's own string
    call [LoadLibraryA]              ; imported by the game
    jmp  0x0040FAA0                  ; the original function, same stack

The proxy's DllMain decides about DPI (``[display]`` ``scale`` and
``high_dpi``).  The game's own LoadLibrary later only adds a reference.  If
the load fails, the result is ignored and the game reports it where it always
did.  eax/ecx/edx are free at the call (cdecl).

Revert: write ``E8 35 09 00 00`` back at 0x0040F166 and zero the cave (or
rebuild from Phase 7).  The input is never overwritten; the original bytes,
the string and the empty cave are guarded.
"""

from __future__ import annotations

import argparse
import struct
import sys
from pathlib import Path

from patch_display_phase3 import expected_bytes, va_to_file_offset


CALL_VA = 0x0040F166
CREATE_WINDOW_VA = 0x0040FAA0
# push esi ; call 0x0040FAA0 ; add esp, 4 ; test eax, eax
CALL_CONTEXT_VA = CALL_VA - 1
CALL_CONTEXT = bytes.fromhex("56 E8 35 09 00 00 83 C4 04 85 C0")
DLL_NAME_VA = 0x0043E334
DLL_NAME = b"QTIM32.DLL\0"
LOAD_LIBRARY_IAT = 0x0044C35C  # [LoadLibraryA]
CAVE_VA = 0x004385D0         # zero slack 0x004385CC..0x00438600 (Phase 5 ends)


def rel32(from_va: int, length: int, target: int) -> bytes:
    return struct.pack("<i", target - (from_va + length))


def build_cave() -> bytes:
    code = b"\x68" + struct.pack("<I", DLL_NAME_VA)
    code += b"\xFF\x15" + struct.pack("<I", LOAD_LIBRARY_IAT)
    code += b"\xE9" + rel32(CAVE_VA + len(code), 5, CREATE_WINDOW_VA)
    return code


def patch(source: Path, destination: Path) -> None:
    source = source.resolve()
    destination = destination.resolve()
    if source == destination:
        raise ValueError("refusing to overwrite the input executable")
    if destination.exists():
        raise FileExistsError(f"destination already exists: {destination}")
    if not source.is_file():
        raise FileNotFoundError(source)

    data = bytearray(source.read_bytes())
    cave = build_cave()
    call_offset = va_to_file_offset(data, CALL_VA)
    cave_offset = va_to_file_offset(data, CAVE_VA)
    expected_bytes(data, va_to_file_offset(data, CALL_CONTEXT_VA),
                   CALL_CONTEXT, f"window creation call VA 0x{CALL_VA:08X}")
    expected_bytes(data, va_to_file_offset(data, DLL_NAME_VA), DLL_NAME,
                   f"DLL name VA 0x{DLL_NAME_VA:08X}")
    expected_bytes(data, cave_offset, bytes(len(cave)),
                   f"Phase 8 code cave VA 0x{CAVE_VA:08X}")
    replacement = b"\xE8" + rel32(CALL_VA, 5, CAVE_VA)
    data[call_offset:call_offset + len(replacement)] = replacement
    data[cave_offset:cave_offset + len(cave)] = cave

    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_bytes(data)
    print(f"wrote {destination}")
    print(f"call VA 0x{CALL_VA:08X} file 0x{call_offset:X}: "
          f"{CALL_CONTEXT[1:6].hex(' ')} -> {replacement.hex(' ')}")
    print(f"code cave VA 0x{CAVE_VA:08X} file 0x{cave_offset:X} "
          f"({len(cave)} bytes): {cave.hex(' ')}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--dest", type=Path, required=True)
    args = parser.parse_args()
    try:
        patch(args.source, args.dest)
    except Exception as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
