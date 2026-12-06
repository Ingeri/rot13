; ROT13 one byte at a time. Input: RDI = buffer, RSI = byte count.
; Output: RAX = original byte count. Only ASCII letters are changed.
rot13_buffer:
    mov rax, rsi
    test rsi, rsi
    jz .done
.next:
    mov dl, [rdi]
    cmp dl, 'A'
    jb .lower_check
    cmp dl, 'Z'
    ja .lower_check
    add dl, 13
    cmp dl, 'Z'
    jbe .store
    sub dl, 26
    jmp .store
.lower_check:
    cmp dl, 'a'
    jb .store
    cmp dl, 'z'
    ja .store
    add dl, 13
    cmp dl, 'z'
    jbe .store
    sub dl, 26
.store:
    mov [rdi], dl
    inc rdi
    dec rsi
    jnz .next
.done:
    ret
