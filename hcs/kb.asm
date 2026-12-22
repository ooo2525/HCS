CPU 8086

get_key:
    mov ah, 00h
    int 16h
    ret

key_available:
    mov ah, 01h
    int 16h
    ret
