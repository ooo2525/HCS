//HCS filesystem creation utility
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>

#define DISK_SIZE       163840
#define SECTOR_SIZE     512
#define TOTAL_SECTORS   320

#define ROOT_LBA        1
#define ROOT_ENTRIES    32
#define ENTRY_SIZE      16

#define FILE_START_LBA  32
#define FILE_SECTORS    9
#define FILE_SIZE       (FILE_SECTORS * SECTOR_SIZE)

static void write16(uint8_t *p, uint16_t value)
{
    p[0] = (uint8_t)value;
    p[1] = (uint8_t)(value >> 8);
}

static uint16_t read16(const uint8_t *p)
{
    return (uint16_t)p[0] | ((uint16_t)p[1] << 8);
}

static void make_name(const char *input, uint8_t name[11])
{
    memset(name, ' ', 11);

    const char *dot = strrchr(input, '.');

    size_t base_len = dot ? (size_t)(dot - input) : strlen(input);
    size_t ext_len = dot ? strlen(dot + 1) : 0;

    if (base_len < 1 || base_len > 8 || ext_len > 3)
        return;

    for (size_t i = 0; i < base_len; i++)
    {
        unsigned char c = (unsigned char)input[i];

        if (!isalnum(c) && c != '_')
            return;

        name[i] = (uint8_t)toupper(c);
    }

    for (size_t i = 0; i < ext_len; i++)
    {
        unsigned char c = (unsigned char)dot[1 + i];

        if (!isalnum(c) && c != '_')
            return;

        name[8 + i] = (uint8_t)toupper(c);
    }
}

static int valid_name(const uint8_t name[11])
{
    for (int i = 0; i < 11; i++)
        if (name[i] != ' ' &&
            !isalnum((unsigned char)name[i]) &&
            name[i] != '_')
            return 0;

    return name[0] != ' ';
}

static int format_disk(const char *path)
{
    uint8_t disk[DISK_SIZE];
    memset(disk, 0, sizeof(disk));

    uint8_t *root = disk + ROOT_LBA * SECTOR_SIZE;

    for (int i = 0; i < ROOT_ENTRIES; i++)
    {
        uint8_t *entry = root + i * ENTRY_SIZE;

        memset(entry, 0, ENTRY_SIZE);

        uint16_t start = FILE_START_LBA + i * FILE_SECTORS;
        uint16_t end = start + FILE_SECTORS - 1;

        write16(entry + 11, start);
        write16(entry + 13, end);
    }

    FILE *f = fopen(path, "wb");

    if (!f)
    {
        perror("Cannot create disk");
        return 1;
    }

    int ok = fwrite(disk, 1, DISK_SIZE, f) == DISK_SIZE;

    if (fclose(f) != 0)
        ok = 0;

    if (!ok)
    {
        fprintf(stderr, "Disk write failed.\n");
        return 1;
    }

    printf("Formatted %s\n", path);
    printf("160 KB, 320 sectors, 32 file slots.\n");

    return 0;
}

static int put_file(const char *disk_path, const char *host_path)
{
    uint8_t disk[DISK_SIZE];
    uint8_t name[11];

    make_name(host_path, name);

    if (!valid_name(name))
    {
        fprintf(stderr, "Invalid 8.3 filename.\n");
        return 1;
    }

    FILE *f = fopen(disk_path, "rb+");

    if (!f)
    {
        perror("Cannot open disk");
        return 1;
    }

    if (fread(disk, 1, DISK_SIZE, f) != DISK_SIZE)
    {
        fprintf(stderr, "Invalid disk image.\n");
        fclose(f);
        return 1;
    }

    FILE *src = fopen(host_path, "rb");

    if (!src)
    {
        perror("Cannot open source file");
        fclose(f);
        return 1;
    }

    if (fseek(src, 0, SEEK_END) != 0)
    {
        fclose(src);
        fclose(f);
        return 1;
    }

    long size = ftell(src);

    if (size < 0 || size > FILE_SIZE)
    {
        fprintf(stderr, "File too large (maximum 4608 bytes).\n");
        fclose(src);
        fclose(f);
        return 1;
    }

    rewind(src);

    uint8_t data[FILE_SIZE];
    memset(data, 0, FILE_SIZE);

    if (fread(data, 1, (size_t)size, src) != (size_t)size)
    {
        fprintf(stderr, "Cannot read source file.\n");
        fclose(src);
        fclose(f);
        return 1;
    }

    fclose(src);

    uint8_t *root = disk + ROOT_LBA * SECTOR_SIZE;
    int slot = -1;

    for (int i = 0; i < ROOT_ENTRIES; i++)
    {
        uint8_t *entry = root + i * ENTRY_SIZE;

        if (memcmp(entry, name, 11) == 0)
        {
            fprintf(stderr, "File already exists.\n");
            fclose(f);
            return 1;
        }

        if (entry[0] == 0x00 && slot == -1)
            slot = i;
    }

    if (slot == -1)
    {
        fprintf(stderr, "No free directory entries.\n");
        fclose(f);
        return 1;
    }

    uint8_t *entry = root + slot * ENTRY_SIZE;

    uint16_t start = read16(entry + 11);
    uint16_t end = read16(entry + 13);

    if (start != FILE_START_LBA + slot * FILE_SECTORS ||
        end != start + FILE_SECTORS - 1 ||
        end >= TOTAL_SECTORS)
    {
        fprintf(stderr, "Invalid allocation entry.\n");
        fclose(f);
        return 1;
    }

    if (fseek(f, start * SECTOR_SIZE, SEEK_SET) != 0 ||
        fwrite(data, 1, FILE_SIZE, f) != FILE_SIZE)
    {
        fprintf(stderr, "Disk write failed.\n");
        fclose(f);
        return 1;
    }

    memcpy(entry, name, 11);

    if (fseek(f, ROOT_LBA * SECTOR_SIZE, SEEK_SET) != 0 ||
        fwrite(root, 1, SECTOR_SIZE, f) != SECTOR_SIZE)
    {
        fprintf(stderr, "Directory write failed.\n");
        fclose(f);
        return 1;
    }

    fclose(f);

    printf("Stored %s in slot %d (LBA %u-%u).\n",
           host_path, slot, start, end);

    return 0;
}

static int extract_file(const char *disk_path,
                        const char *filename,
                        const char *output_path)
{
    uint8_t disk[DISK_SIZE];
    uint8_t name[11];

    make_name(filename, name);

    if (!valid_name(name))
    {
        fprintf(stderr, "Invalid 8.3 filename.\n");
        return 1;
    }

    FILE *f = fopen(disk_path, "rb");

    if (!f)
    {
        perror("Cannot open disk");
        return 1;
    }

    if (fread(disk, 1, DISK_SIZE, f) != DISK_SIZE)
    {
        fprintf(stderr, "Invalid disk image.\n");
        fclose(f);
        return 1;
    }

    fclose(f);

    uint8_t *root = disk + ROOT_LBA * SECTOR_SIZE;

    for (int i = 0; i < ROOT_ENTRIES; i++)
    {
        uint8_t *entry = root + i * ENTRY_SIZE;

        if (memcmp(entry, name, 11) != 0)
            continue;

        uint16_t start = read16(entry + 11);
        uint16_t end = read16(entry + 13);

        if (start != FILE_START_LBA + i * FILE_SECTORS ||
            end != start + FILE_SECTORS - 1 ||
            end >= TOTAL_SECTORS)
        {
            fprintf(stderr, "Invalid allocation entry.\n");
            return 1;
        }

        FILE *out = fopen(output_path, "wb");

        if (!out)
        {
            perror("Cannot create output file");
            return 1;
        }

        size_t offset = start * SECTOR_SIZE;

        int ok = fwrite(disk + offset, 1, FILE_SIZE, out) == FILE_SIZE;

        if (fclose(out) != 0)
            ok = 0;

        if (!ok)
        {
            fprintf(stderr, "Extraction failed.\n");
            return 1;
        }

        printf("Extracted %s to %s (%d bytes).\n",
               filename, output_path, FILE_SIZE);

        return 0;
    }

    fprintf(stderr, "File not found.\n");
    return 1;
}

static void usage(const char *program)
{
    printf("Usage:\n");
    printf("  %s format disk.img\n", program);
    printf("  %s put disk.img host_file\n", program);
    printf("  %s extract disk.img 8.3_name output_file\n", program);
}

int main(int argc, char **argv)
{
    if (argc < 3)
    {
        usage(argv[0]);
        return 1;
    }

    if (strcmp(argv[1], "format") == 0 && argc == 3)
        return format_disk(argv[2]);

    if (strcmp(argv[1], "put") == 0 && argc == 4)
        return put_file(argv[2], argv[3]);

    if (strcmp(argv[1], "extract") == 0 && argc == 5)
        return extract_file(argv[2], argv[3], argv[4]);

    usage(argv[0]);
    return 1;
}
