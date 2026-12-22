CPU 8086

get_time:
    mov ah, 02h
    int 1Ah
    ret

get_date:
    mov ah, 04h
    int 1Ah
    ret
