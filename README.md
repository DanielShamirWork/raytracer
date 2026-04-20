# A Minimal Raytracer 

A simple raytracer written in x86-64 assembly, using x87 floating point instructions
Inspired by the business card raytracer by Paul Heckbert
And the article about it by Fabien Sanglard
https://fabiensanglard.net/rayTracing_back_of_business_card/

# Requirements

Requires the gcc compiler and nasm assembler.
Requires python to generate the spheres (optional, you can use the provided spheres_asm.txt and spheres_c.txt files)

# Compile and Run

Edit the ASSEMBLY variable in Makefile to choose the C or Assembly implementation

To compile and run:

```bash
./make clean run
```

# NOTES:
    - Choose the resolution of the framebuffer and window in main.c
    - Choose the number of spheres and their properties in generate_spheres_for_asm.py/generate_spheres_for_c.py (or edit spheres_asm.txt manually)
    - The assembly version is much faster (but is by no means optimized), the C version is much slower, but is much easier to read and understand