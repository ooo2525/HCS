BITS 16

CPU 8086

; AX = LBA
; Output: CH, CL, DH

lba_to_chs:
    xor dx, dx
    mov si, 8
    div si

    mov ch, al
    mov cl, dl
    inc cl
    xor dh, dh
    ret


; AX = LBA, ES:BX = buffer, DL = drive
; Reads 9 sectors, CF = 1 on error

read_file:
    mov si, 9

.read:
    push ax
    push bx
    push dx
    push si

    mov di, 3

.retry:
    call lba_to_chs

    mov ah, 0x02
    mov al, 1
    int 0x13
    jnc .done

    mov ah, 0
    int 0x13

    dec di
    jnz .retry

    pop si
    pop dx
    pop bx
    pop ax

    xor ax, ax
    stc
    ret

.done:
    pop si
    pop dx
    pop bx
    pop ax

    inc ax
    add bx, 512

    dec si
    jnz .read

    xor ax, ax
    clc
    ret


; AX = LBA, ES:BX = buffer, DL = drive
; Writes 9 sectors, CF = 1 on error

write_file:
    mov si, 9

.write:
    push ax
    push bx
    push dx
    push si

    mov di, 3

.retry:
    call lba_to_chs

    mov ah, 0x03
    mov al, 1
    int 0x13
    jnc .done

    mov ah, 0
    int 0x13

    dec di
    jnz .retry

    pop si
    pop dx
    pop bx
    pop ax

    xor ax, ax
    stc
    ret

.done:
    pop si
    pop dx
    pop bx
    pop ax

    inc ax
    add bx, 512

    dec si
    jnz .write

    xor ax, ax
    clc
    ret

; AX = file number (1-32)
; DS:SI = filename pointer (11 bytes)
; Root directory at 0000:0500

set_filename:
    dec ax
    mov cl, 4
    shl ax, cl
    add ax, 0x0500

    push es
    push di
    push si
    push cx

    mov di, ax
    push ds
    pop es

    ; Destination must be segment 0, address 0x500+
    push es
    xor ax, ax
    mov es, ax

    mov cx, 11
    rep movsb

    pop es
    pop cx
    pop si
    pop di
    ret

; DS:SI = 11-byte filename
; Returns:
; AX = file number (1-32), or 0 if not found
; BX = starting LBA

find_file:
    push cx
    push dx
    push di
    push si
    push es

    xor dx, dx
    mov es, dx

    mov di, 0x0500
    mov dx, 1

.next:
    push si
    push di

    mov cx, 11
    repe cmpsb

    pop di
    pop si

    je .found

    add di, 16
    inc dx
    cmp dx, 33
    jne .next

    xor ax, ax
    xor bx, bx
    jmp .done

.found:
    mov ax, dx
    mov bx, [es:di+11]

.done:
    pop es
    pop si
    pop di
    pop dx
    pop cx
    ret

; Read and display all root directory filenames
; No arguments

read_directory:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es

    xor ax, ax
    mov es, ax

    mov di, 0x0500
    mov cx, 32

.next:
    cmp byte [es:di], 0
    je .skip

    mov si, di
    mov dx, 11

.print:
    mov al, [es:si]
    mov ah, 0Eh
    mov bh, 0
    int 10h
    inc si
    dec dx
    jnz .print

    mov al, 13
    mov ah, 0Eh
    int 10h
    mov al, 10
    int 10h

.skip:
    add di, 16
    loop .next

    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
