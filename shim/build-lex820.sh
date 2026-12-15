#!/bin/bash
# Build the LeEco Le Max 2 (lex820, MSM8996) shim: start.S + pixel.c + pstore.c + console.c,
# wrapped in a stock-style v0 boot.img by tools/mkboot-v0.sh.
# Usage: [WDT_SECS=120] shim/build-lex820.sh STOCK_BOOT.img [PAYLOAD] -> shim/out/lex820-boot.img
set -euo pipefail
stock=$(realpath "$1")
payload=${2:+$(realpath "$2")}
cd "$(dirname "$0")"
X=aarch64-linux-gnu-
command -v ${X}gcc >/dev/null || X=aarch64-elf-
CFLAGS="-O2 -ffreestanding -nostdlib -fno-pic -mgeneral-regs-only -mstrict-align -fno-stack-protector -Wall -Wextra -DLEX820 -DWDT_SECS=${WDT_SECS:-120}"
mkdir -p out/lex820
for f in start.S pixel.c pstore.c console.c fdt.c loader.c; do
	${X}gcc $CFLAGS -c $f -o out/lex820/${f%.*}.o
done
abs=$(${X}readelf -r out/lex820/pixel.o out/lex820/pstore.o out/lex820/console.o out/lex820/fdt.o out/lex820/loader.o | grep -c ABS64 || true)
[ "$abs" = 0 ] || { echo "error: $abs absolute relocations in C objects" >&2; exit 1; }
${X}gcc $CFLAGS -static -T shim.ld -Wl,--build-id=none -Wl,--no-warn-rwx-segments -Wl,-N \
	out/lex820/start.o out/lex820/pixel.o out/lex820/pstore.o out/lex820/console.o out/lex820/fdt.o out/lex820/loader.o -o out/lex820/shim.elf
${X}objcopy -O binary out/lex820/shim.elf out/lex820/Image
size=$(${X}nm out/lex820/shim.elf | awk '$3=="_end"{print $1}')
truncate -s $((16#$size)) out/lex820/Image
[ -z "$payload" ] || cat "$payload" >> out/lex820/Image
../tools/mkboot-v0.sh "$stock" out/lex820/Image out/lex820-boot.img
${X}gcc $CFLAGS -c stub.c -o out/lex820/stub.o
${X}gcc $CFLAGS -static -T shim.ld -Wl,--build-id=none -Wl,--no-warn-rwx-segments -Wl,-N \
	out/lex820/stub.o out/lex820/pstore.o -o out/lex820/stub.elf
${X}objcopy -O binary out/lex820/stub.elf out/lex820/stub.bin
size=$(${X}nm out/lex820/stub.elf | awk '$3=="_end"{print $1}')
truncate -s $((16#$size)) out/lex820/stub.bin
