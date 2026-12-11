; keyboard.asm - key layout table, geometry, drawing and hit testing
default rel

%include "src/defs.inc"

extern XSetForeground, XFillRectangle, XDrawRectangle, XDrawString
extern XTextWidth, strlen
extern display, window, gc, font, pressed_key
extern shift_on, caps_on

global layout_keys, draw_keyboard, key_at

; KEYDEF row, width_in_quarters, keysym, "label", "shifted label"
; The label strings go to .rodata, the KEY record stays in .data.
%macro KEYDEF 5
    [section .rodata]
%%lbl:  db %4, 0
%%slbl: db %5, 0
    __SECT__
    istruc KEY
        at KEY.row,    dd %1
        at KEY.wq,     dd %2
        at KEY.x,      dd 0
        at KEY.y,      dd 0
        at KEY.w,      dd 0
        at KEY.h,      dd 0
        at KEY.sym,    dq %3
        at KEY.label,  dq %%lbl
        at KEY.slabel, dq %%slbl
    iend
%endmacro

section .data
keys:
    ; ---- row 0 ----
    KEYDEF 0, 4, '`', "`", "~"
    KEYDEF 0, 4, '1', "1", "!"
    KEYDEF 0, 4, '2', "2", "@"
    KEYDEF 0, 4, '3', "3", "#"
    KEYDEF 0, 4, '4', "4", "$"
    KEYDEF 0, 4, '5', "5", "%"
    KEYDEF 0, 4, '6', "6", "^"
    KEYDEF 0, 4, '7', "7", "&"
    KEYDEF 0, 4, '8', "8", "*"
    KEYDEF 0, 4, '9', "9", "("
    KEYDEF 0, 4, '0', "0", ")"
    KEYDEF 0, 4, '-', "-", "_"
    KEYDEF 0, 4, '=', "=", "+"
    KEYDEF 0, 8, XK_BackSpace, "Backspace", "Backspace"
    ; ---- row 1 ----
    KEYDEF 1, 6, XK_Tab, "Tab", "Tab"
    KEYDEF 1, 4, 'q', "q", "Q"
    KEYDEF 1, 4, 'w', "w", "W"
    KEYDEF 1, 4, 'e', "e", "E"
    KEYDEF 1, 4, 'r', "r", "R"
    KEYDEF 1, 4, 't', "t", "T"
    KEYDEF 1, 4, 'y', "y", "Y"
    KEYDEF 1, 4, 'u', "u", "U"
    KEYDEF 1, 4, 'i', "i", "I"
    KEYDEF 1, 4, 'o', "o", "O"
    KEYDEF 1, 4, 'p', "p", "P"
    KEYDEF 1, 4, '[', "[", "{"
    KEYDEF 1, 4, ']', "]", "}"
    KEYDEF 1, 6, '\', "\", "|"
    ; ---- row 2 ----
    KEYDEF 2, 7, XK_Caps_Lock, "Caps", "Caps"
    KEYDEF 2, 4, 'a', "a", "A"
    KEYDEF 2, 4, 's', "s", "S"
    KEYDEF 2, 4, 'd', "d", "D"
    KEYDEF 2, 4, 'f', "f", "F"
    KEYDEF 2, 4, 'g', "g", "G"
    KEYDEF 2, 4, 'h', "h", "H"
    KEYDEF 2, 4, 'j', "j", "J"
    KEYDEF 2, 4, 'k', "k", "K"
    KEYDEF 2, 4, 'l', "l", "L"
    KEYDEF 2, 4, ';', ";", ":"
    KEYDEF 2, 4, "'", "'", '"'
    KEYDEF 2, 9, XK_Return, "Enter", "Enter"
    ; ---- row 3 ----
    KEYDEF 3, 9, XK_Shift_L, "Shift", "Shift"
    KEYDEF 3, 4, 'z', "z", "Z"
    KEYDEF 3, 4, 'x', "x", "X"
    KEYDEF 3, 4, 'c', "c", "C"
    KEYDEF 3, 4, 'v', "v", "V"
    KEYDEF 3, 4, 'b', "b", "B"
    KEYDEF 3, 4, 'n', "n", "N"
    KEYDEF 3, 4, 'm', "m", "M"
    KEYDEF 3, 4, ',', ",", "<"
    KEYDEF 3, 4, '.', ".", ">"
    KEYDEF 3, 4, '/', "/", "?"
    KEYDEF 3, 11, XK_Escape, "Esc", "Esc"
    ; ---- row 4 ----
    KEYDEF 4, 14, SYM_MOVE, "Move", "Move"
    KEYDEF 4, 32, ' ', "Space", "Space"
    KEYDEF 4, 14, SYM_CLOSE, "Close", "Close"
keys_end:

NUM_KEYS equ (keys_end - keys) / KEY_size

section .text


layout_keys:
    lea  rsi, [keys]            ; rsi = current KEY*
    mov  ecx, NUM_KEYS          ; ecx = keys left
    mov  r8d, -1                ; r8d = row of the previous key
    xor  r9d, r9d               ; r9d = column, in quarter units
.next:
    mov  eax, [rsi + KEY.row]
    cmp  eax, r8d
    je   .same_row
    mov  r8d, eax               ; new row: restart from column 0
    xor  r9d, r9d
.same_row:
    ; x = MARGIN + column * QUARTER
    imul edx, r9d, QUARTER
    add  edx, MARGIN
    mov  [rsi + KEY.x], edx
    ; y = MARGIN + row * UNIT
    imul edx, eax, UNIT
    add  edx, MARGIN
    mov  [rsi + KEY.y], edx
    ; w = width * QUARTER - GAP
    mov  eax, [rsi + KEY.wq]
    imul edx, eax, QUARTER
    sub  edx, GAP
    mov  [rsi + KEY.w], edx
    mov  dword [rsi + KEY.h], UNIT - GAP
    add  r9d, eax               ; advance the column
    add  rsi, KEY_size          ; move to the next record
    dec  ecx
    jnz  .next
    ret


key_at:
    lea  rax, [keys]
    mov  ecx, NUM_KEYS
.loop:
    cmp  qword [rax + KEY.sym], 0       ; skip empty slots
    je   .skip
    mov  edx, [rax + KEY.x]
    cmp  edi, edx
    jl   .skip                          ; x < key.x
    add  edx, [rax + KEY.w]
    cmp  edi, edx
    jge  .skip                          ; x >= key.x + key.w
    mov  edx, [rax + KEY.y]
    cmp  esi, edx
    jl   .skip
    add  edx, [rax + KEY.h]
    cmp  esi, edx
    jge  .skip
    ret                                 ; hit: rax already points to the key
.skip:
    add  rax, KEY_size
    dec  ecx
    jnz  .loop
    xor  eax, eax                       ; no key found
    ret


draw_keyboard:
    push rbx
    push r12                    ; 2 pushes + return address: rsp is 8 mod 16
    sub  rsp, 8                 ; re-align the stack to 16 before calling
    lea  rbx, [keys]
    mov  r12d, NUM_KEYS
.loop:
    cmp  qword [rbx + KEY.sym], 0
    je   .skip
    mov  rdi, rbx
    call draw_key
.skip:
    add  rbx, KEY_size
    dec  r12d
    jnz  .loop
    add  rsp, 8
    pop  r12
    pop  rbx
    ret

; ------------------------------------------------------------------
; draw_key(rdi = KEY*) - draw one key: filled box, border, centered label
; ------------------------------------------------------------------
draw_key:
    push rbp
    mov  rbp, rsp
    push rbx                    ; rbx = KEY*
    push r12                    ; r12 = label string
    push r13                    ; r13 = label length
    push r14                    ; r14 = text x position
    sub  rsp, 16                ; space for the 7th argument (stays aligned)
    mov  rbx, rdi

    ; ---- pick the fill color ----
    mov  edx, COLOR_KEY
    cmp  rbx, [pressed_key]
    je   .active
    mov  rax, [rbx + KEY.sym]
    cmp  rax, XK_Shift_L
    jne  .not_shift
    cmp  byte [shift_on], 0
    jne  .active
.not_shift:
    cmp  rax, XK_Caps_Lock
    jne  .fill
    cmp  byte [caps_on], 0
    je   .fill
.active:
    mov  edx, COLOR_ACTIVE
.fill:
    mov  rdi, [display]
    mov  rsi, [gc]
    call XSetForeground

    ; XFillRectangle(dpy, win, gc, x, y, w, h)
    mov  rdi, [display]
    mov  rsi, [window]
    mov  rdx, [gc]
    mov  ecx, [rbx + KEY.x]
    mov  r8d, [rbx + KEY.y]
    mov  r9d, [rbx + KEY.w]
    mov  eax, [rbx + KEY.h]
    mov  [rsp], rax             ; 7th argument goes on the stack
    call XFillRectangle

    ; ---- border ----
    mov  rdi, [display]
    mov  rsi, [gc]
    mov  edx, COLOR_BORDER
    call XSetForeground

    mov  rdi, [display]
    mov  rsi, [window]
    mov  rdx, [gc]
    mov  ecx, [rbx + KEY.x]
    mov  r8d, [rbx + KEY.y]
    mov  r9d, [rbx + KEY.w]
    dec  r9d                    ; the outline is drawn 1 pixel larger
    mov  eax, [rbx + KEY.h]
    dec  eax
    mov  [rsp], rax
    call XDrawRectangle

    ; ---- choose the label: shifted if Shift, or Caps on a letter ----
    mov  r12, [rbx + KEY.label]
    cmp  byte [shift_on], 0
    jne  .use_shifted
    cmp  byte [caps_on], 0
    je   .label_ready
    mov  rax, [rbx + KEY.sym]
    cmp  rax, 'a'
    jb   .label_ready
    cmp  rax, 'z'
    ja   .label_ready
.use_shifted:
    mov  r12, [rbx + KEY.slabel]
.label_ready:
    mov  rdi, r12
    call strlen
    mov  r13, rax

    ; text x = key.x + (key.w - text_width) / 2
    mov  rdi, [font]
    mov  rsi, r12
    mov  edx, r13d
    call XTextWidth
    mov  r14d, [rbx + KEY.w]
    sub  r14d, eax
    sar  r14d, 1                ; signed divide by 2
    add  r14d, [rbx + KEY.x]

    mov  rdi, [display]
    mov  rsi, [gc]
    mov  edx, COLOR_TEXT
    call XSetForeground

    ; XDrawString(dpy, win, gc, x, y, string, length)
    mov  rdi, [display]
    mov  rsi, [window]
    mov  rdx, [gc]
    mov  ecx, r14d
    mov  r8d, [rbx + KEY.h]
    shr  r8d, 1
    add  r8d, [rbx + KEY.y]
    add  r8d, 5                 ; baseline slightly below the middle
    mov  r9, r12
    mov  [rsp], r13
    call XDrawString

    lea  rsp, [rbp - 32]        ; drop locals, point at the saved registers
    pop  r14
    pop  r13
    pop  r12
    pop  rbx
    pop  rbp
    ret

section .note.GNU-stack noalloc noexec nowrite progbits