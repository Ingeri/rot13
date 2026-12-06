global _start

%define SYS_read       0
%define SYS_write      1
%define SYS_close      3
%define SYS_exit       60
%define SYS_openat     257
%define AT_FDCWD       -100
%define O_RDONLY       0
%define O_WRONLY       1
%define O_CREAT        64
%define O_TRUNC        512

section .data
    msg_missing_output db "rot13: -o requires an output file path", 10
    len_missing_output equ $ - msg_missing_output
    msg_bad_args db "usage: rot13 [-o output_file] [input_file]", 10
    len_bad_args equ $ - msg_bad_args
    msg_input db "rot13: could not open input file", 10
    len_input equ $ - msg_input
    msg_output db "rot13: could not open output file", 10
    len_output equ $ - msg_output
    msg_read db "rot13: error reading input", 10
    len_read equ $ - msg_read
    msg_write db "rot13: error writing output", 10
    len_write equ $ - msg_write

section .bss
    buffer resb 4096

section .text
_start:
    ; Linux process entry: [rsp] is argc, followed by argv pointers.
    mov r12, [rsp]
    lea r13, [rsp + 8]
    mov r14, 0                  ; input fd (stdin by default)
    mov r15, 1                  ; output fd (stdout by default)
    xor ebx, ebx                ; input was opened by us?
    xor ebp, ebp                ; output was opened by us?
    xor r8d, r8d                ; saw an input path?
    xor r9d, r9d                ; argv index

.parse:
    inc r9
    cmp r9, r12
    jae .parsed
    mov rdi, [r13 + r9*8]
    cmp byte [rdi], '-'
    jne .input_arg
    cmp byte [rdi + 1], 'o'
    jne .bad_args
    cmp byte [rdi + 2], 0
    jne .bad_args
    inc r9
    cmp r9, r12
    jae .missing_output
    cmp ebp, 0
    jne .bad_args
    mov rsi, [r13 + r9*8]
    mov eax, SYS_openat
    mov edi, AT_FDCWD
    mov edx, O_WRONLY | O_CREAT | O_TRUNC
    mov r10d, 0644o
    syscall
    test rax, rax
    js .output_error
    mov r15, rax
    mov ebp, 1
    jmp .parse

.input_arg:
    cmp r8d, 0
    jne .bad_args
    mov rsi, [r13 + r9*8]
    mov eax, SYS_openat
    mov edi, AT_FDCWD
    mov edx, O_RDONLY
    syscall
    test rax, rax
    js .input_error
    mov r14, rax
    mov r8d, 1
    mov ebx, 1
    jmp .parse

.parsed:
.read_loop:
    mov eax, SYS_read
    mov rdi, r14
    lea rsi, [rel buffer]
    mov edx, 4096
    syscall
    test rax, rax
    js .read_error
    jz .success
    mov rdi, buffer
    mov rsi, rax
    call rot13_buffer
    mov r10, rax                ; bytes remaining to write
    lea r11, [rel buffer]
.write_loop:
    test r10, r10
    jz .read_loop
    mov eax, SYS_write
    mov rdi, r15
    mov rsi, r11
    mov rdx, r10
    syscall
    test rax, rax
    jle .write_error
    add r11, rax
    sub r10, rax
    jmp .write_loop

.success:
    test ebx, ebx
    jz .close_output_success
    mov eax, SYS_close
    mov rdi, r14
    syscall
.close_output_success:
    test ebp, ebp
    jz .exit_success
    mov eax, SYS_close
    mov rdi, r15
    syscall
.exit_success:
    xor edi, edi
    jmp .exit

.missing_output:
    lea rsi, [rel msg_missing_output]
    mov edx, len_missing_output
    jmp .error_message
.bad_args:
    lea rsi, [rel msg_bad_args]
    mov edx, len_bad_args
    jmp .error_message
.input_error:
    lea rsi, [rel msg_input]
    mov edx, len_input
    jmp .error_message
.output_error:
    lea rsi, [rel msg_output]
    mov edx, len_output
    jmp .error_message
.read_error:
    lea rsi, [rel msg_read]
    mov edx, len_read
    jmp .error_message
.write_error:
    lea rsi, [rel msg_write]
    mov edx, len_write
.error_message:
    mov edi, 2
    call write_stderr
    mov edi, 1
.exit:
    mov eax, SYS_exit
    syscall

; Write the complete static error message to stderr, including partial writes.
write_stderr:
    mov r8, rsi
    mov r9, rdx
.loop:
    test r9, r9
    jz .done
    mov eax, SYS_write
    mov rsi, r8
    mov rdx, r9
    syscall
    test rax, rax
    jle .done
    add r8, rax
    sub r9, rax
    jmp .loop
.done:
    ret

%include "rot13.asm"
