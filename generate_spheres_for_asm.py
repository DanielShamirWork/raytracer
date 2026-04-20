from math import cos, sin, pi
from random import random

spheres = open('spheres_asm.txt', 'w')
spheres.write("align 4\n")
spheres.write("spheres:\n")

angle = 0
dist = 3
radius = 5
step = 45
num_spheres = 0
while angle < 360*8:
    x = radius * cos(angle * pi / 180) + random()
    y = 10 + radius * sin(angle * pi / 180) + random()
    z = 4 + dist * 1.0 + random()
    color = (random(), random(), random())
    reflectivity = num_spheres % 2
    spheres.write(f"    dd {x:.2f}, {y:.2f}, {z:.2f}\n")
    spheres.write(f"    dd {color[0]:.2f}, {color[1]:.2f}, {color[2]:.2f}\n")
    spheres.write(f"    db {reflectivity}, 0, 0, 0\n")
    angle += step
    dist += 1
    num_spheres += 1

spheres.write(f"\nNUM_SPHERES equ {num_spheres}\n")
spheres.close()
