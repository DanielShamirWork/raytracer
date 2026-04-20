#include <stdint.h>
#include <math.h>

typedef struct vec3 {
    float x,y,z;
} vec3;

vec3 add_vector(vec3 a, vec3 b) {
    vec3 result;
    result.x = a.x + b.x;
    result.y = a.y + b.y;
    result.z = a.z + b.z;
    return result;
}

vec3 sub_vector(vec3 a, vec3 b) {
    vec3 result;
    result.x = a.x - b.x;
    result.y = a.y - b.y;
    result.z = a.z - b.z;
    return result;
}

vec3 mul_scalar(vec3 a, float b) {
    vec3 result;
    result.x = a.x * b;
    result.y = a.y * b;
    result.z = a.z * b;
    return result;
}

float dot(vec3 a, vec3 b) {
    return a.x * b.x + a.y * b.y + a.z * b.z;
}

vec3 normalize(vec3 a) {
    vec3 result;
    float length = dot(a, a);
    if (length == 0)
        return a;

    length = sqrt(length);
    result.x = a.x / length;
    result.y = a.y / length;
    result.z = a.z / length;
    return result;
}

vec3 horizon_color = {1.0f, 1.0f, 1.0f};
vec3 zenith_color = {0.0f, 0.0f, 1.0f};
vec3 ground_color_1 = {0.2f, 0.2f, 0.2f};
vec3 ground_color_2 = {0.8f, 0.8f, 0.8f};

vec3 sky_or_ground(vec3 origin, vec3 direction) {
    if(direction.y > 0.0f) { // if the direction is pointing upwards, sky
        float t = direction.y;
        return add_vector(mul_scalar(horizon_color, 1.0f - t), mul_scalar(zenith_color, t));
    } else { // if the direction is pointing downwards, ground
        float t = -origin.y / direction.y;
        vec3 hit_point = add_vector(origin, mul_scalar(direction, t));
        int x = (int)floorf(hit_point.x / 4.0f);
        int z = (int)floorf(hit_point.z / 4.0f);
        if(((x + z) % 2 + 2) % 2 == 0) {
            return ground_color_1;
        } else {
            return ground_color_2;
        }
    }
}

typedef struct sphere {
    vec3 center;
    vec3 color;
    uint8_t reflective;
} sphere;

float intersect_sphere(vec3 origin, vec3 direction, sphere s) {
    vec3 oc = sub_vector(origin, s.center);
    float a = dot(direction, direction);
    float b = 2.0f * dot(oc, direction);
    float c = dot(oc, oc) - 1.0f;
    float discriminant = b * b - 4 * a * c;
    if (discriminant < 0)
        return -1;

    float t1 = (-b - sqrt(discriminant)) / (2.0f * a);
    float t2 = (-b + sqrt(discriminant)) / (2.0f * a);

    if (t1 > 0.01f) return t1;
    if (t2 > 0.01f) return t2;

    return -1;
}

// sphere spheres[] = {
//     {{2,11,7}, {1,0,0}, 0}, // red
//     {{-2,11,7}, {0,1,0}, 0}, // green
//     {{0,8,7}, {0,0,1}, 1}, // blue
//     {{0,12,7}, {1,1,0}, 1}, // yellow
// };

// #define NUM_SPHERES 4

#include "spheres_c.txt"

float closest_t = 1e9f;
int64_t closest_i = -1;

void find_closest_sphere(vec3 origin, vec3 direction) {
    closest_t = 1e9f;
    closest_i = -1;
    for(uint64_t i = 0; i < NUM_SPHERES; i++) { // iterate through all spheres
        float t = intersect_sphere(origin, direction, spheres[i]);
        if (t > 0.01f && t < closest_t) {
            closest_t = t;
            closest_i = i;
        }
    }
}

vec3 sample(vec3 origin, vec3 direction, uint64_t iterations);

vec3 reflect(vec3 origin, vec3 direction, uint64_t iterations) {
    vec3 intersection_point = add_vector(origin, mul_scalar(direction, closest_t));
    vec3 normal = normalize(sub_vector(intersection_point, spheres[closest_i].center));
    vec3 new_direction = normalize(sub_vector(direction, mul_scalar(normal, 2 * dot(direction, normal))));
    return sample(intersection_point, new_direction, iterations);
}

#define MAX_ITERATIONS 10

vec3 sample(vec3 origin, vec3 direction, uint64_t iterations) {
    if (iterations >= MAX_ITERATIONS) {
        return sky_or_ground(origin, direction);
    }

    find_closest_sphere(origin, direction);

    if (closest_i != -1) {
        if(spheres[closest_i].reflective) {
            return reflect(origin, direction, iterations + 1);
        } else {
            return spheres[closest_i].color;
        }
    }

    return sky_or_ground(origin, direction);
}

void render(uint8_t* buffer, uint64_t width, uint64_t height) {
    vec3 origin = {0.0f, 10.0f, 0.0f};

    for (uint64_t y = 0; y < height; y++) {
        for (uint64_t x = 0; x < width; x++) {

            // normalize coordinates to between -0.5 and 0.5
            float xx = (float)x / width - 0.5f;
            float yy = (float)(height - y) / height - 0.5f;

            // direction from origin to pixel
            vec3 direction = {xx, yy, 1.0f};
            direction = normalize(direction);

            vec3 color = sample(origin, direction, 0);

            uint64_t index = (y * width + x) * 3;
            buffer[index] = (uint8_t)(color.x * 255);
            buffer[index + 1] = (uint8_t)(color.y * 255);
            buffer[index + 2] = (uint8_t)(color.z * 255);
        }
    }
}