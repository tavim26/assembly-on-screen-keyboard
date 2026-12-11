ASM     := nasm
ASFLAGS := -f elf64 -g -F dwarf   # -g -F dwarf = debug info for GDB
BUILD   := build
OSK_OBJ := $(BUILD)/main.o $(BUILD)/keyboard.o $(BUILD)/input.o

all: $(BUILD)/osk $(BUILD)/hello $(BUILD)/hello_c

# Pattern rules: build/X.o comes from src/X.asm or examples/X.asm
$(BUILD)/%.o: src/%.asm | $(BUILD)
	$(ASM) $(ASFLAGS) $< -o $@

$(BUILD)/%.o: examples/%.asm | $(BUILD)
	$(ASM) $(ASFLAGS) $< -o $@

# The keyboard objects must be rebuilt when the shared definitions change
$(OSK_OBJ): src/defs.inc

# The keyboard: gcc links it with Xlib and the XTest extension
$(BUILD)/osk: $(OSK_OBJ)
	gcc -no-pie $^ -o $@ -lX11 -lXtst

# Learning examples
$(BUILD)/hello: $(BUILD)/hello.o
	ld $< -o $@

$(BUILD)/hello_c: $(BUILD)/hello_c.o
	gcc -no-pie $< -o $@

$(BUILD):
	mkdir -p $(BUILD)

run: $(BUILD)/osk
	./$(BUILD)/osk

clean:
	rm -rf $(BUILD)

.PHONY: all run clean