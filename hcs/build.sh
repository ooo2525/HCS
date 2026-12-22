#!/bin/sh
set -e

echo "[1/5] Assembling bootloader..."
nasm -f bin boot.asm -o boot.bin

echo "[2/5] Assembling kernel..."
nasm -f bin kernel.asm -o kernel.bin

echo "[3/5] Assembling shell..."
nasm -f bin shell.asm -o shell.bin

echo "[4/5] Creating disk image..."
./mkfs format disk.img

echo "[5/5] Installing files..."

# LBA 0: Bootloader
dd if=boot.bin of=disk.img bs=512 seek=0 count=1 conv=notrunc status=none

# LBA 2-24: Kernel
dd if=kernel.bin of=disk.img bs=512 seek=2 count=23 conv=notrunc status=none

# First file slot: SHELL.BIN (LBA 32-40)
./mkfs put disk.img shell.bin

echo "Build complete: disk.img"
