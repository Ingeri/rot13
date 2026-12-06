NASM ?= nasm
LD ?= ld

.PHONY: all clean

all: rot13

main.o: main.asm rot13.asm
	$(NASM) -f elf64 -o $@ main.asm

rot13: main.o
	$(LD) -o $@ main.o

clean:
	rm -f main.o rot13
