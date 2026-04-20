from math import cos, sin, pi
from random import random

spheres = open('spheres_c.txt', 'w')
spheres.write("sphere spheres[] = {\n")

angle = 0
dist = 3
radius = 5
step = 45
num_spheres = 0
while angle < 360*4:
    x = radius * cos(angle * pi / 180) + random()
    y = 10 + radius * sin(angle * pi / 180) + random()
    z = 4 + dist * 0.8 + random()
    color = (random(), random(), random())
    reflectivity = num_spheres % 2
    spheres.write(f"\t{{{{{x:.2f}f,{y:.2f}f,{z:.2f}f}}, {{ {color[0]:.2f}f, {color[1]:.2f}f, {color[2]:.2f}f}}, {reflectivity}}},\n")
    angle += step
    dist += 1
    num_spheres += 1

spheres.truncate()
spheres.write("};\n\n")
spheres.write(f"#define NUM_SPHERES {num_spheres}")
spheres.close()
