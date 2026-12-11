; main.asm - program entry point: X11 setup and the event loop
default rel

%include "src/defs.inc"

extern XOpenDisplay, XCloseDisplay, XDefaultScreen, XRootWindow
extern XCreateSimpleWindow, XMapWindow, XSelectInput, XStoreName
extern XCreateGC, XLoadQueryFont, XSetFont
extern XInternAtom, XSetWMProtocols, XSetWMHints, XChangeProperty
extern XNextEvent, XMoveWindow
extern layout_keys, draw_keyboard, key_at, press_key

global display, window, gc, font, pressed_key

section .rodata
    title        db "ASM Keyboard", 0
    font_name    db "9x15bold", 0
    font_backup  db "fixed", 0
    s_wm_delete  db "WM_DELETE_WINDOW", 0
    s_net_state  db "_NET_WM_STATE", 0
    s_net_above  db "_NET_WM_STATE_ABOVE", 0
    s_wtype      db "_NET_WM_WINDOW_TYPE", 0
    s_wdock      db "_NET_WM_WINDOW_TYPE_DOCK", 0
    err_display  db "Cannot open X display", 10, 0

section .bss
    display      resq 1         ; Display*      connection to the X server
    window       resq 1         ; Window        our window id
    gc           resq 1         ; GC            graphics context used to draw
    font         resq 1         ; XFontStruct*  font used for key labels
    pressed_key  resq 1         ; KEY*          key under the mouse, or 0
    wm_delete    resq 1         ; Atom          WM_DELETE_WINDOW
    above_atom   resq 1         ; Atom          _NET_WM_STATE_ABOVE
    dock_atom    resq 1         ; Atom          _NET_WM_WINDOW_TYPE_DOCK
    grab_x       resd 1         ; int   mouse x inside the window when a drag began
    grab_y       resd 1         ; int   mouse y inside the window when a drag began
    dragging     resb 1         ; 1 while the Move key is held
    event        resb XEVENT_SIZE
    hints        resb WMHINTS_SIZE

section .text
    global main

main:
    push rbp
    mov  rbp, rsp
    push rbx                    ; rbx = screen number (callee-saved)
    sub  rsp, 24                ; room for stack arguments, keeps rsp 16-aligned

    ; --- connect to the X server: display = XOpenDisplay(NULL) ---
    xor  edi, edi
    call XOpenDisplay
    test rax, rax
    jz   .no_display
    mov  [display], rax

    ; --- create the window ---
    mov  rdi, rax
    call XDefaultScreen
    mov  ebx, eax

    mov  rdi, [display]
    mov  esi, ebx
    call XRootWindow            ; rax = root window (the parent)

    ; XCreateSimpleWindow(dpy, parent, x, y, w, h, border_w, border, bg)
    mov  rdi, [display]
    mov  rsi, rax
    mov  edx, 100
    mov  ecx, 100
    mov  r8d, WIN_W
    mov  r9d, WIN_H
    mov  qword [rsp], 0         ; 7th arg: border width
    mov  qword [rsp + 8], 0     ; 8th arg: border color
    mov  qword [rsp + 16], COLOR_BG ; 9th arg: background color
    call XCreateSimpleWindow
    mov  [window], rax

    mov  rdi, [display]
    mov  rsi, [window]
    lea  rdx, [title]
    call XStoreName

    ; --- never take keyboard focus, so typed keys go to the active app ---
    mov  qword [hints + WMH_FLAGS], InputHint
    mov  dword [hints + WMH_INPUT], 0       ; False
    mov  rdi, [display]
    mov  rsi, [window]
    lea  rdx, [hints]
    call XSetWMHints

    ; --- ask the window manager to keep us above other windows ---
    mov  rdi, [display]
    lea  rsi, [s_net_above]
    xor  edx, edx
    call XInternAtom
    mov  [above_atom], rax

    mov  rdi, [display]
    lea  rsi, [s_net_state]
    xor  edx, edx
    call XInternAtom            ; rax = _NET_WM_STATE

    ; XChangeProperty(dpy, win, property, type=XA_ATOM, format=32,
    ;                 mode=PropModeReplace, data, nelements=1)
    mov  rdi, [display]
    mov  rsi, [window]
    mov  rdx, rax
    mov  ecx, 4                 ; XA_ATOM
    mov  r8d, 32                ; 32-bit items
    xor  r9d, r9d               ; PropModeReplace
    lea  rax, [above_atom]
    mov  [rsp], rax             ; 7th arg: pointer to the data
    mov  qword [rsp + 8], 1     ; 8th arg: number of items
    call XChangeProperty

    ; --- declare the window type "dock": window managers never focus docks ---
    mov  rdi, [display]
    lea  rsi, [s_wdock]
    xor  edx, edx
    call XInternAtom
    mov  [dock_atom], rax

    mov  rdi, [display]
    lea  rsi, [s_wtype]
    xor  edx, edx
    call XInternAtom            ; rax = _NET_WM_WINDOW_TYPE

    mov  rdi, [display]
    mov  rsi, [window]
    mov  rdx, rax
    mov  ecx, 4                 ; XA_ATOM
    mov  r8d, 32
    xor  r9d, r9d               ; PropModeReplace
    lea  rax, [dock_atom]
    mov  [rsp], rax             ; 7th arg: pointer to the data
    mov  qword [rsp + 8], 1     ; 8th arg: number of items
    call XChangeProperty

    ; --- let the close button send us a message instead of killing us ---
    mov  rdi, [display]
    lea  rsi, [s_wm_delete]
    xor  edx, edx
    call XInternAtom
    mov  [wm_delete], rax

    mov  rdi, [display]
    mov  rsi, [window]
    lea  rdx, [wm_delete]
    mov  ecx, 1
    call XSetWMProtocols

    ; --- choose which events we want to receive ---
    mov  rdi, [display]
    mov  rsi, [window]
    mov  edx, ExposureMask | ButtonPressMask | ButtonReleaseMask | ButtonMotionMask
    call XSelectInput

    ; --- graphics context and font ---
    mov  rdi, [display]
    mov  rsi, [window]
    xor  edx, edx
    xor  ecx, ecx
    call XCreateGC
    mov  [gc], rax

    mov  rdi, [display]
    lea  rsi, [font_name]
    call XLoadQueryFont
    test rax, rax
    jnz  .font_ok
    mov  rdi, [display]
    lea  rsi, [font_backup]     ; "fixed" exists on every X server
    call XLoadQueryFont
.font_ok:
    mov  [font], rax
    mov  rdi, [display]
    mov  rsi, [gc]
    mov  rdx, [rax + 8]         ; XFontStruct.fid is at offset 8
    call XSetFont

    call layout_keys            ; compute the pixel position of every key

    mov  rdi, [display]
    mov  rsi, [window]
    call XMapWindow             ; show the window

; ================= event loop =================
.loop:
    mov  rdi, [display]
    lea  rsi, [event]
    call XNextEvent             ; blocks until the next event arrives

    mov  eax, [event + EV_TYPE]
    cmp  eax, Expose
    je   .on_expose
    cmp  eax, ButtonPress
    je   .on_press
    cmp  eax, ButtonRelease
    je   .on_release
    cmp  eax, MotionNotify
    je   .on_motion
    cmp  eax, ClientMessage
    je   .on_client
    jmp  .loop

.on_expose:
    cmp  dword [event + EV_EXPOSE_COUNT], 0 ; redraw only after the last one
    jne  .loop
    call draw_keyboard
    jmp  .loop

.on_press:
    mov  edi, [event + EV_BUTTON_X]
    mov  esi, [event + EV_BUTTON_Y]
    call key_at                 ; rax = KEY* under the mouse, or 0
    test rax, rax
    jz   .loop
    mov  [pressed_key], rax
    mov  rcx, [rax + KEY.sym]
    cmp  rcx, SYM_CLOSE
    je   .quit                  ; the Close key ends the program
    cmp  rcx, SYM_MOVE
    je   .start_drag            ; the Move key starts dragging the window
    mov  rdi, rax
    call press_key              ; send the keystroke
    call draw_keyboard          ; show the key as pressed
    jmp  .loop

.start_drag:
    mov  eax, [event + EV_BUTTON_X]
    mov  [grab_x], eax          ; remember where inside the window we grabbed
    mov  eax, [event + EV_BUTTON_Y]
    mov  [grab_y], eax
    mov  byte [dragging], 1
    call draw_keyboard
    jmp  .loop

.on_motion:
    cmp  byte [dragging], 0
    je   .loop                  ; not dragging: ignore the motion
    mov  edx, [event + EV_ROOT_X]
    sub  edx, [grab_x]          ; new window x = mouse x (screen) - grab offset
    mov  ecx, [event + EV_ROOT_Y]
    sub  ecx, [grab_y]          ; new window y
    mov  rdi, [display]
    mov  rsi, [window]
    call XMoveWindow
    jmp  .loop

.on_release:
    mov  byte [dragging], 0
    mov  qword [pressed_key], 0
    call draw_keyboard
    jmp  .loop

.on_client:
    mov  rax, [event + EV_CLIENT_DATA]
    cmp  rax, [wm_delete]
    jne  .loop                  ; not the close button: ignore

; ================= cleanup =================
.quit:
    mov  rdi, [display]
    call XCloseDisplay
    xor  eax, eax               ; return 0
    jmp  .done

.no_display:
    mov  edi, 2                 ; stderr
    lea  rsi, [err_display]
    mov  edx, 22
    mov  eax, 1                 ; write syscall, as in step 1
    syscall
    mov  eax, 1                 ; return 1

.done:
    mov  rbx, [rbp - 8]         ; restore callee-saved rbx
    leave                       ; mov rsp, rbp + pop rbp
    ret