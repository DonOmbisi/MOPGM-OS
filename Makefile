# Makefile for MOVRAX - Military Persistent Memory OS

# ==============================

# Toolchain

# ==============================

AS = i686-elf-as
CXX = i686-elf-g++

# ==============================

# Directories

# ==============================

SRC_DIR = src
BUILD_DIR = build
BOOT_DIR = $(SRC_DIR)/boot
KERNEL_DIR = $(SRC_DIR)/kernel
INCLUDE_DIR = $(SRC_DIR)/include

# ==============================

# Compiler Flags

# ==============================

CXXFLAGS = -ffreestanding -O2 -Wall -Wextra -g \
           -fno-exceptions -fno-rtti \
           -fno-delete-null-pointer-checks \
           -fno-strict-aliasing \
           -I$(INCLUDE_DIR) -I$(KERNEL_DIR)

LDFLAGS = -T linker.d -nostdlib -ffreestanding

# ==============================

# Source Files

# ==============================

BOOT_ASM = $(BOOT_DIR)/boot.asm
ISR_ASM = $(KERNEL_DIR)/isr.asm
CTX_SWITCH_ASM = $(KERNEL_DIR)/context_switch.asm
CPP_SRC = $(wildcard $(KERNEL_DIR)/*.cpp)

# ==============================

# Object Files

# ==============================

BOOT_OBJ = $(BUILD_DIR)/boot.o
ISR_OBJ = $(BUILD_DIR)/isr.o
CTX_SWITCH_OBJ = $(BUILD_DIR)/context_switch.o
CPP_OBJ = $(patsubst $(KERNEL_DIR)/%.cpp,$(BUILD_DIR)/%.o,$(CPP_SRC))

OBJ = $(BOOT_OBJ) $(ISR_OBJ) $(CTX_SWITCH_OBJ) $(CPP_OBJ)

# ==============================

# Outputs

# ==============================

KERNEL_BIN = kernel.bin
ISO_FILE = mini-os.iso

# ==============================

# Default Target

# ==============================

all: run

# ==============================

# Create Build Directory

# ==============================

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

# ==============================

# Assemble Boot Code

# ==============================

$(BUILD_DIR)/boot.o: $(BOOT_ASM) | $(BUILD_DIR)
	$(AS) $< -o $@

# ==============================

# Assemble ISR

# ==============================

$(BUILD_DIR)/isr.o: $(ISR_ASM) | $(BUILD_DIR)
	$(AS) $< -o $@

# ==============================

# Assemble Context Switch

# ==============================

$(BUILD_DIR)/context_switch.o: $(CTX_SWITCH_ASM) | $(BUILD_DIR)
	$(AS) $< -o $@

# ==============================

# Compile Kernel C++ Files

# ==============================

$(BUILD_DIR)/%.o: $(KERNEL_DIR)/%.cpp | $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) -MMD -MP -c $< -o $@

# ==============================

# Link Kernel

# ==============================

$(KERNEL_BIN): $(OBJ)
	$(CXX) $(LDFLAGS) -o $@ $(OBJ) -lgcc

# ==============================

# Create Bootable ISO

# ==============================

$(ISO_FILE): $(KERNEL_BIN)
	mkdir -p isodir/boot/grub
	cp $(KERNEL_BIN) isodir/boot/
	cp $(BOOT_DIR)/grub.cfg isodir/boot/grub/
	grub-mkrescue -o $(ISO_FILE) isodir

# ==============================

# Run OS

# ==============================

run: $(ISO_FILE)
	cp $(ISO_FILE) /tmp/mini-os.iso
	qemu-system-i386 -cdrom /tmp/mini-os.iso -m 128 -serial stdio -accel tcg,thread=single

# ==============================

# Debug Mode

# ==============================

debug: $(ISO_FILE)
	cp $(ISO_FILE) /tmp/mini-os.iso
	qemu-system-i386 -cdrom /tmp/mini-os.iso -m 128 -s -S

# ==============================

# Debug with GDB

# ==============================

gdb: $(ISO_FILE)
	cp $(ISO_FILE) /tmp/mini-os.iso
	qemu-system-i386 -cdrom /tmp/mini-os.iso -m 128 -s -S &
	sleep 1
	gdb kernel.bin -ex "target remote localhost:1234"

# ==============================

# Clean Build

# ==============================

clean:
	rm -rf $(BUILD_DIR) isodir $(KERNEL_BIN) $(ISO_FILE)

# ==============================

# Dependencies

# ==============================

-include $(BUILD_DIR)/*.d

.PHONY: all run debug gdb clean
