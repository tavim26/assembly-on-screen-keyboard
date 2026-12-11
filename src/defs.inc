; defs.inc - constants shared by all source files

; ---- X11 event types (from X11/X.h) ----
KeyPress        equ 2
MotionNotify    equ 6
ButtonPress     equ 4
ButtonRelease   equ 5
Expose          equ 12
ClientMessage   equ 33

; ---- X11 event masks ----
ButtonPressMask   equ 1 << 2
ButtonReleaseMask equ 1 << 3
ButtonMotionMask  equ 1 << 13   ; motion events while a button is held
ExposureMask      equ 1 << 15

; ---- Field offsets inside the 192-byte XEvent union (x86-64) ----
EV_TYPE         equ 0           ; int  type          (every event)
EV_BUTTON_X     equ 64          ; int  x             (XButtonEvent)
EV_BUTTON_Y     equ 68          ; int  y             (XButtonEvent)
EV_ROOT_X       equ 72          ; int  x_root        (XButtonEvent/XMotionEvent)
EV_ROOT_Y       equ 76          ; int  y_root        (XButtonEvent/XMotionEvent)
EV_EXPOSE_COUNT equ 56          ; int  count         (XExposeEvent)
EV_CLIENT_DATA  equ 56          ; long data.l[0]     (XClientMessageEvent)
XEVENT_SIZE     equ 192

; ---- XWMHints (only the fields we use) ----
InputHint       equ 1           ; flag: the "input" field is valid
WMH_FLAGS       equ 0           ; long flags
WMH_INPUT       equ 8           ; Bool input
WMHINTS_SIZE    equ 56

; ---- Window geometry (pixels) ----
UNIT            equ 48          ; size of a normal key cell
QUARTER         equ UNIT / 4    ; key widths will be given in quarter units
GAP             equ 4           ; space between keys
MARGIN          equ 8           ; space around the keyboard
ROWS            equ 5
COLS_Q          equ 60          ; widest row = 15 units = 60 quarters
WIN_W           equ MARGIN * 2 + COLS_Q * QUARTER - GAP
WIN_H           equ MARGIN * 2 + ROWS * UNIT - GAP

; ---- Colors  ----
COLOR_BG        equ 0x202428

; ---- KeySyms (from X11/keysymdef.h) ----
XK_BackSpace    equ 0xff08
XK_Tab          equ 0xff09
XK_Return       equ 0xff0d
XK_Escape       equ 0xff1b
XK_Shift_L      equ 0xffe1
XK_Caps_Lock    equ 0xffe5
; printable ASCII characters have keysym == ASCII code ('a' = 0x61, ...)

; ---- Special keys: private codes, not real KeySyms ----
SYM_MOVE        equ 0x10001     ; drag handle: moves the window
SYM_CLOSE       equ 0x10002     ; closes the program

; ---- More colors ----
COLOR_KEY       equ 0x3a3f45
COLOR_ACTIVE    equ 0x2e7dd1
COLOR_BORDER    equ 0x5a6068
COLOR_TEXT      equ 0xf0f0f0

; ---- One key of the keyboard ----
struc KEY
    .row:    resd 1             ; row index, 0 = top row
    .wq:     resd 1             ; width in quarter units (4 = normal key)
    .x:      resd 1             ; pixel geometry, filled by layout_keys
    .y:      resd 1
    .w:      resd 1
    .h:      resd 1
    .sym:    resq 1             ; KeySym sent when the key is clicked
    .label:  resq 1             ; pointer to normal label (C string)
    .slabel: resq 1             ; pointer to shifted label (C string)
endstruc

; Mark the stack as non-executable (silences a linker warning)
section .note.GNU-stack noalloc noexec nowrite progbits