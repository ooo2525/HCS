BITS 16
ORG 0x0700

CPU 8086

;filessystem layout
;root directory laoded at 0x0500 in ram
;files each 9 sectors
;entries store 8.3 filename lba start and lba end

start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00
    sti

    ;pop and save boot drive
    pop dx
    mov [drv], dl

    ; Set video mode 03h (80x25 text)
    mov ax, 0x0003
    int 0x10

.install_int_ff:
    cli

    xor ax, ax
    mov es, ax

    mov word [es:0x03FC], int_ff_handler
    mov word [es:0x03FE], cs

    sti

stshell:
    xor ax, ax
    mov es, ax

    mov si, shellname
    mov di, 16
    int 0xFF

    mov ax, bx
    mov bx, 0x3000

    mov di, 1
    int 0xFF

    jmp 0x3000

halt:
    cli
    hlt
    jmp halt

ret_drv:
    mov dl, [drv]
    ret

set_drv:
    mov [drv], dl
    ret

reboot:
    int 19h
    ret

int_ff_handler:
    cmp di, 1
    je  disp1

    cmp di, 2
    je disp2

    cmp di, 3
    je disp3

    cmp di, 4
    je disp4

    cmp di, 5
    je disp5

    cmp di, 6
    je disp6

    cmp di, 7
    je disp7

    cmp di, 8
    je disp8

    cmp di, 9
    je disp9

    cmp di, 10
    je disp10

    cmp di, 11
    je disp11

    cmp di, 12
    je disp12

    cmp di, 13
    je disp13

    cmp di, 14
    je disp14

    cmp di, 15
    je disp15

    cmp di, 16
    je disp16

    cmp di, 17
    je disp17

    iret

disp1:
    call read_file
    iret

disp2:
    call write_file
    iret

disp3:
    call ret_drv
    iret

disp4:
    call set_drv
    iret

disp5:
    call set_filename
    iret

disp6:
    call print_string
    iret

disp7:
    call cls
    iret

disp8:
    call set_cursor
    iret

disp9:
    call get_cursor
    iret

disp10:
    call get_key
    iret

disp11:
    call key_available
    iret

disp12:
    call reboot
    iret

disp13:
    call get_time
    iret

disp14:
    call get_date
    iret

disp15:
    call stshell

disp16:
    call find_file
    iret

disp17:
    call read_directory
    iret

%include 'fs.asm'
%include 'graphics.asm'
%include 'kb.asm'
%include 'td.asm'

drv db 0
shellname db 'SHELL   BIN'
times 23*512-($-$$) db 0
