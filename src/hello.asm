section .data
    msg     db  "Hello, World!", 10   ; 10 = newline
    msg_len equ $ - msg               ; length of the message

section .text
    global _start

_start:
    mov rax, 1          ; syscall 1 = write
    mov rdi, 1          ; fd 1 = stdout
    mov rsi, msg        ; text address
    mov rdx, msg_len    
    syscall

    mov rax, 60         ; syscall 60 = exit
    xor rdi, rdi        ; exit code 0
    syscall