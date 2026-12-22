BITS 16
ORG 0x7C00

CPU 8086

%macro READ 4
    mov byte [retries], 3

%%retry:
    xor ax, ax
    mov es, ax
    mov bx, %4

    mov ah, 0x02
    mov al, %3
    mov ch, %1
    mov cl, %2
    mov dh, 0
    mov dl, [boot_drive]

    int 0x13
    jnc %%done

    xor ah, ah
    mov dl, [boot_drive]
    int 0x13

    dec byte [retries]
    jnz %%retry

    jmp disk_error

%%done:
%endmacro


start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00
    sti

    mov [boot_drive], dl

    ; Root directory: LBA 1 -> 0x0500
    READ 0, 2, 1, 0x0500

    ; Kernel: LBA 2-7
    READ 0, 3, 6, 0x0700

    ; Kernel: LBA 8-15
    READ 1, 1, 8, 0x1300

    ; Kernel: LBA 16-23
    READ 2, 1, 8, 0x2300

    ; Kernel: LBA 24
    READ 3, 1, 1, 0x3300

    ;push boot drive and jump to kernel
    mov dl, [boot_drive]
    push dx

    jmp 0x0000:0x0700


disk_error:
    mov si, error_message

.print:
    lodsb
    test al, al
    jz .halt

    mov ah, 0x0E
    mov bx, 0x0007
    int 0x10
    jmp .print

.halt:
    cli
    hlt
    jmp .halt


boot_drive db 0
retries db 0
error_message db 'Disk read error!', 0

times 510-($-$$) db 0
dw 0xAA55

