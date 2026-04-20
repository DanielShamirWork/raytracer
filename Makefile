CC = gcc
AS = nasm

CFLAGS = -Wall -Wextra -O0 -g
ASFLAGS = -f elf64 -g

TARGET = raytracer
OBJS = main.o raytracer.o

ASSEMBLY = 1

all: $(TARGET)

run: $(TARGET)
	./$(TARGET)

$(TARGET): $(OBJS)
	$(CC) $(CFLAGS) -o $@ $^ -lm -lX11

main.o: main.c
	$(CC) $(CFLAGS) -c $< -o $@

ifeq ($(ASSEMBLY), 1)
raytracer.o: raytracer.asm spheres_asm.txt
	$(AS) $(ASFLAGS) $< -o $@
else
raytracer.o: raytracer.c spheres_c.txt
	$(CC) $(CFLAGS) -c $< -o $@
endif

spheres_c.txt: generate_spheres_for_c.py
	python generate_spheres_for_c.py

spheres_asm.txt: generate_spheres_for_asm.py
	python generate_spheres_for_asm.py

clean:
	rm -f $(OBJS) $(TARGET) spheres_c.txt spheres_asm.txt

.PHONY: all clean
