# Assembly On-Screen Keyboard

A virtual keyboard for Linux (X11), written entirely in **x86-64 assembly** (NASM). It opens a small window with a full keyboard layout and types into whichever application has focus.

Built as a learning project: Xlib draws the window, XTest sends the keystrokes, and everything else is hand-written assembly.

## Features

- Full QWERTY layout: letters, numbers, punctuation, Backspace, Tab, Enter, Esc, Space
- Shift (applies to the next key) and Caps Lock, with labels that update
- Does not steal keyboard focus, so keys go to the app you are typing in
- Draggable window (hold the **Move** key) and a **Close** key
- No application logic in C: only calls into Xlib, XTest and `strlen`

## Requirements

- Linux with an **X11** session (tested on Linux Mint Cinnamon). Wayland sessions are not supported.
- NASM, GCC, GDB (optional), and the X11 development libraries:

```bash
sudo apt install nasm build-essential gdb libx11-dev libxtst-dev
```

## Build and run

```bash
make        # build everything into build/
make run    # build and start the keyboard
make clean  # remove build/
```

## Usage

1. Click in the application you want to type into.
2. Click keys on the on-screen keyboard.
3. **Shift**: click it, then click one key. **Caps**: toggles Caps Lock.
4. **Move**: hold and drag to reposition the window. **Close**: quits.

## Project structure

```text
.
├── Makefile
├── src/
│   ├── defs.inc       # constants, X11 offsets, the KEY structure
│   ├── main.asm       # X11 setup and the event loop
│   ├── keyboard.asm   # key layout table, drawing, click detection
│   └── input.asm      # XTest: sends the keystrokes, Shift and Caps state
└── .vscode/           # build (Ctrl+Shift+B) and debug (F5) configuration
```

## How it works

1. `main.asm` opens a connection to the X server, creates a dock-type window (so the window manager never focuses it) and starts an event loop.
2. The layout is a table of `KEY` records in `keyboard.asm`; `layout_keys` computes each key's pixel position from its row and width.
3. A click is matched to a key by `key_at`; `press_key` in `input.asm` converts the key's KeySym to a KeyCode and sends press and release events with `XTestFakeKeyEvent`.

## Debugging

Binaries are built with DWARF debug info. In VS Code, install the *C/C++* extension and press **F5**, or from a terminal:

```bash
gdb build/osk
```

## Limitations

- X11 only. Under Wayland, XTest cannot inject keys into other applications.
- Caps Lock state is tracked by the program, so it can get out of sync if you also use the physical Caps Lock key.
- US layout only.