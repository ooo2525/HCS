BITS 16
CPU 8086
ORG 0x3000

start:
shell_loop:
    ; Print prompt
    mov ah, 0Eh
    mov al, '>'
    mov bh, 0
    int 10h

    call read_command

    ; VER
    mov si, cmd_ver
    call compare_command
    cmp ax, 1
    je command_ver

    ; DIR
    mov si, cmd_dir
    call compare_command
    cmp ax, 1
    je command_dir

    ; CLS
    mov si, cmd_cls
    call compare_command
    cmp ax, 1
    je command_cls

    ; REBOOT
    mov si, cmd_reboot
    call compare_command
    cmp ax, 1
    je command_reboot

    ; Unknown command
    mov si, msg_unknown
    call print
    jmp shell_loop


; --------------------------------
; Read command into command_buffer
; --------------------------------

read_command:
    push ax
    push bx
    push di
    push si

    mov bx, 0

.read:
    mov di, 10
    int 0FFh

    ; Enter
    cmp al, 13
    je .done

    ; Backspace
    cmp al, 8
    je .backspace

    ; Ignore control characters
    cmp al, 32
    jb .read

    ; Maximum 63 characters
    cmp bx, 63
    jae .read

    mov [command_buffer + bx], al
    inc bx

    ; Echo character
    mov ah, 0Eh
    mov bh, 0
    int 10h

    jmp .read

.backspace:
    cmp bx, 0
    je .read

    dec bx
    mov byte [command_buffer + bx], 0

    mov ah, 0Eh
    mov al, 8
    mov bh, 0
    int 10h

    mov al, ' '
    int 10h

    mov al, 8
    int 10h

    jmp .read

.done:
    mov byte [command_buffer + bx], 0

    ; New line
    mov ah, 0Eh
    mov al, 13
    mov bh, 0
    int 10h

    mov al, 10
    int 10h

    pop si
    pop di
    pop bx
    pop ax
    ret


; --------------------------------
; Compare command_buffer with DS:SI
; Returns AX = 1 if equal, AX = 0 otherwise
; --------------------------------

compare_command:
    push bx
    push si
    push di

    mov di, command_buffer

.compare:
    mov al, [si]
    mov bl, [di]

    cmp al, bl
    jne .not_equal

    cmp al, 0
    je .equal

    inc si
    inc di
    jmp .compare

.equal:
    mov ax, 1
    jmp .finish

.not_equal:
    xor ax, ax

.finish:
    pop di
    pop si
    pop bx
    ret


; --------------------------------
; Print null-terminated DS:SI string
; --------------------------------

print:
    mov di, 6
    int 0FFh
    ret


; --------------------------------
; Commands
; --------------------------------

command_ver:
    mov si, msg_version
    call print
    jmp shell_loop

command_dir:
    mov di, 17
    int 0FFh
    jmp shell_loop

command_cls:
    mov di, 7
    int 0FFh
    jmp shell_loop

command_reboot:
    mov di, 12
    int 0FFh
    jmp shell_loop


; --------------------------------
; Data
; --------------------------------

cmd_ver     db 'VER', 0
cmd_dir     db 'DIR', 0
cmd_cls     db 'CLS', 0
cmd_reboot  db 'REBOOT', 0

msg_version db 'HCS v0.1', 13, 10, 0
msg_unknown db 'Unknown command', 13, 10, 0

command_buffer times 64 db 0
