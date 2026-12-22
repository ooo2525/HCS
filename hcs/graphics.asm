BITS 16
CPU 8086

;DS:SI = pointer to null-terminated string
print_string:
    push ax
    push bx
    push si

.next:
    lodsb
    test al, al
    jz .done

    mov ah, 0Eh
    mov bh, 0
    int 10h

    jmp .next

.done:
    pop si
    pop bx
    pop ax
    ret


;clear 80x25 text screen
cls:
    push ax
    push bx
    push cx
    push dx

    mov ah, 06h
    mov al, 0
    mov bh, 07h
    mov cx, 0000h
    mov dx, 184Fh
    int 10h

    mov ah, 02h
    mov bh, 0
    mov dx, 0000h
    int 10h

    pop dx
    pop cx
    pop bx
    pop ax
    ret

set_cursor:
    mov ah, 02h
    mov bh, 0
    int 10h
    ret

get_cursor:
    mov ah, 03h
    mov bh, 0
    int 10h
    ret
