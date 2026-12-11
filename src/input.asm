; input.asm - send fake keystrokes to the focused application with XTest
default rel

%include "src/defs.inc"

extern XKeysymToKeycode, XTestFakeKeyEvent, XFlush
extern display

global press_key, shift_on, caps_on

section .data
    shift_on db 0               ; 1 = Shift latched for the next key
    caps_on  db 0               ; 1 = Caps Lock is on

section .text


fake_key:
    push rbx                    ; also aligns the stack to 16
    mov  ebx, esi
    mov  rsi, rdi
    mov  rdi, [display]
    call XKeysymToKeycode       ; al = keycode (0 if not in the keymap)
    test al, al
    jz   .done
    mov  rdi, [display]
    movzx esi, al               ; zero-extend the 8-bit KeyCode
    mov  edx, ebx               ; True = press, False = release
    xor  ecx, ecx               ; delay = CurrentTime (0)
    call XTestFakeKeyEvent
.done:
    pop  rbx
    ret


tap_key:
    push rbx
    mov  rbx, rdi
    mov  esi, 1
    call fake_key
    mov  rdi, rbx
    xor  esi, esi
    call fake_key
    pop  rbx
    ret


press_key:
    push rbx
    mov  rbx, [rdi + KEY.sym]   ; rbx = keysym of the clicked key

    cmp  rbx, XK_Shift_L
    jne  .not_shift
    xor  byte [shift_on], 1     ; Shift only latches; nothing is sent yet
    jmp  .done

.not_shift:
    cmp  rbx, XK_Caps_Lock
    jne  .normal
    xor  byte [caps_on], 1      ; remember the state for the labels
    mov  rdi, rbx
    call tap_key                ; and toggle the real Caps Lock
    jmp  .flush

.normal:
    cmp  byte [shift_on], 0
    je   .no_shift
    mov  edi, XK_Shift_L        ; hold Shift down ...
    mov  esi, 1
    call fake_key
.no_shift:
    mov  rdi, rbx               ; ... tap the key ...
    call tap_key
    cmp  byte [shift_on], 0
    je   .flush
    mov  edi, XK_Shift_L        ; ... and release Shift
    xor  esi, esi
    call fake_key
    mov  byte [shift_on], 0     ; one-shot: Shift applies to one key only

.flush:
    mov  rdi, [display]
    call XFlush                 ; send the queued requests to the server now
.done:
    pop  rbx
    ret

section .note.GNU-stack noalloc noexec nowrite progbits