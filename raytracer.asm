default rel
global render

section .text

; vec3 struct: 3 x 32-bit floats (12 bytes)
struc vec3
    .x: resd 1       ; offset 0
    .y: resd 1       ; offset 4
    .z: resd 1       ; offset 8
endstruc

struc sphere
    .center_x: resd 1
    .center_y: resd 1
    .center_z: resd 1
    .color_x: resd 1
    .color_y: resd 1
    .color_z: resd 1
    .reflective: resb 1
    .padding: resb 3
endstruc

; vec3 add_vector(vec3 a, vec3 b)
; in:  xmm0/xmm1/xmm2 = a.x, a.y, a.z
;      xmm3/xmm4/xmm5 = b.x, b.y, b.z
; out: xmm0/xmm1/xmm2 = result.x, result.y, result.z
add_vector:
    addss xmm0, xmm3
    addss xmm1, xmm4
    addss xmm2, xmm5
    ret

; vec3 sub_vector(vec3 a, vec3 b)
; in:  xmm0/xmm1/xmm2 = a.x, a.y, a.z
;      xmm3/xmm4/xmm5 = b.x, b.y, b.z
; out: xmm0/xmm1/xmm2 = result.x, result.y, result.z
sub_vector:
    subss xmm0, xmm3
    subss xmm1, xmm4
    subss xmm2, xmm5
    ret

; vec3 mul_scalar(vec3 a, float b)
; in:  xmm0/xmm1/xmm2 = a.x, a.y, a.z
;      xmm3 = b
; out: xmm0/xmm1/xmm2 = result.x, result.y, result.z
mul_scalar:
    mulss xmm0, xmm3
    mulss xmm1, xmm3
    mulss xmm2, xmm3
    ret

; float dot(vec3 a, vec3 b)
; in:  xmm0/xmm1/xmm2 = a.x, a.y, a.z
;      xmm3/xmm4/xmm5 = b.x, b.y, b.z
; out: xmm0 = result
dot:
    mulss xmm0, xmm3
    mulss xmm1, xmm4
    mulss xmm2, xmm5
    addss xmm0, xmm1
    addss xmm0, xmm2
    ret

; vec3 normalize(vec3 a)
; in:  xmm0/xmm1/xmm2 = a.x, a.y, a.z
; out: xmm0/xmm1/xmm2 = result.x, result.y, result.z
normalize:
    ; Compute length inline to avoid call/clobbering issues
    movaps xmm6, xmm0
    mulss xmm6, xmm6     ; xmm6 = x*x
    
    movaps xmm7, xmm1
    mulss xmm7, xmm7     ; xmm7 = y*y
    addss xmm6, xmm7     ; xmm6 = x*x + y*y
    
    movaps xmm7, xmm2
    mulss xmm7, xmm7     ; xmm7 = z*z
    addss xmm6, xmm7     ; xmm6 = x*x + y*y + z*z
    
    sqrtss xmm6, xmm6    ; xmm6 = sqrt(x*x + y*y + z*z) (length)
    
    ; Divide original x, y, z by length
    divss xmm0, xmm6
    divss xmm1, xmm6
    divss xmm2, xmm6
    ret

; float intersect_sphere(vec3 origin, vec3 direction, sphere* s)
; in:  xmm0/xmm1/xmm2 = origin.x, y, z
;      xmm3/xmm4/xmm5 = direction.x, y, z
;      rdi = pointer to sphere
; out: xmm0 = intersection t (or -1.0 if miss)
intersect_sphere:
    ; oc = origin - s.center
    movaps xmm6, xmm0
    subss xmm6, [rdi + sphere.center_x]   ; oc.x
    movaps xmm7, xmm1
    subss xmm7, [rdi + sphere.center_y]   ; oc.y
    movaps xmm8, xmm2
    subss xmm8, [rdi + sphere.center_z]   ; oc.z

    ; a = dot(dir, dir)
    movaps xmm9, xmm3
    mulss xmm9, xmm9
    movaps xmm10, xmm4
    mulss xmm10, xmm10
    addss xmm9, xmm10
    movaps xmm10, xmm5
    mulss xmm10, xmm10
    addss xmm9, xmm10      ; xmm9 = a

    ; b = 2.0 * dot(oc, dir)
    movaps xmm10, xmm6
    mulss xmm10, xmm3
    movaps xmm11, xmm7
    mulss xmm11, xmm4
    addss xmm10, xmm11
    movaps xmm11, xmm8
    mulss xmm11, xmm5
    addss xmm10, xmm11     ; dot(oc, dir)
    mulss xmm10, [const_2_0] ; xmm10 = b

    ; c = dot(oc, oc) - 1.0
    movaps xmm11, xmm6
    mulss xmm11, xmm6
    movaps xmm12, xmm7
    mulss xmm12, xmm12
    addss xmm11, xmm12
    movaps xmm12, xmm8
    mulss xmm12, xmm12
    addss xmm11, xmm12     ; dot(oc, oc)
    subss xmm11, [const_1_0] ; xmm11 = c

    ; discriminant = b*b - 4*a*c
    movaps xmm12, xmm10
    mulss xmm12, xmm10     ; xmm12 = b*b
    movaps xmm13, [const_4_0]
    mulss xmm13, xmm9      ; 4*a
    mulss xmm13, xmm11     ; 4*a*c
    subss xmm12, xmm13     ; xmm12 = discriminant

    ; if discriminant < 0 return -1.0
    xorps xmm13, xmm13
    comiss xmm12, xmm13
    jb .no_intersect

    ; sqrt(discriminant)
    sqrtss xmm12, xmm12    ; xmm12 = sqrt(disc)

    ; -b
    movaps xmm13, xmm10
    xorps xmm13, [sign_bit]

    ; 2*a
    movaps xmm14, xmm9
    mulss xmm14, [const_2_0]

    ; t1 = (-b - sqrt(disc)) / (2*a)
    movaps xmm15, xmm13
    subss xmm15, xmm12
    divss xmm15, xmm14

    ; t2 = (-b + sqrt(disc)) / (2*a)
    movaps xmm8, xmm13
    addss xmm8, xmm12
    divss xmm8, xmm14

    movss xmm7, [const_0_01]

    comiss xmm15, xmm7
    ja .return_t1

    comiss xmm8, xmm7
    ja .return_t2

.no_intersect:
    movss xmm0, [const_neg_1_0]
    ret

.return_t1:
    movaps xmm0, xmm15
    ret

.return_t2:
    movaps xmm0, xmm8
    ret

; void find_closest_sphere(vec3 origin, vec3 direction)
; in:  xmm0/xmm1/xmm2 = origin.x, origin.y, origin.z
;      xmm3/xmm4/xmm5 = direction.x, direction.y, direction.z
find_closest_sphere:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    sub rsp, 32    ; local space for saving 6 floats, aligns to 16-bytes

    ; save origin and direction to stack
    movss [rsp], xmm0
    movss [rsp+4], xmm1
    movss [rsp+8], xmm2
    movss [rsp+12], xmm3
    movss [rsp+16], xmm4
    movss [rsp+20], xmm5

    ; initialize globals
    movss xmm7, [const_1e9]
    movss [closest_t], xmm7
    mov qword [closest_i], -1

    xor rbx, rbx          ; rbx = i = 0
    lea r12, [rel spheres]

.loop:
    cmp rbx, NUM_SPHERES
    jge .done

    ; load arguments for intersect_sphere
    movss xmm0, [rsp]
    movss xmm1, [rsp+4]
    movss xmm2, [rsp+8]
    movss xmm3, [rsp+12]
    movss xmm4, [rsp+16]
    movss xmm5, [rsp+20]
    mov rdi, r12
    
    call intersect_sphere

    ; xmm0 = t. Check t > 0.01 && t < closest_t
    movss xmm1, [const_0_01]
    comiss xmm0, xmm1
    jbe .next_sphere
    
    movss xmm1, [closest_t]
    comiss xmm0, xmm1
    jae .next_sphere

    ; new closest!
    movss [closest_t], xmm0
    mov [closest_i], rbx

.next_sphere:
    add r12, 28         ; sizeof(sphere)
    inc rbx
    jmp .loop

.done:
    add rsp, 32
    pop r12
    pop rbx
    pop rbp
    ret

; vec3 sky_or_ground(vec3 origin, vec3 direction)
; in:  xmm0/xmm1/xmm2 = origin.x, origin.y, origin.z
;      xmm3/xmm4/xmm5 = direction.x, direction.y, direction.z
; out: xmm0/xmm1/xmm2 = color
sky_or_ground:
    push rbp
    mov rbp, rsp
    sub rsp, 32                   ; local storage for xmm saves

    ; check if direction.y > 0 (sky) or <= 0 (ground)
    xorps xmm6, xmm6
    comiss xmm4, xmm6             ; compare direction.y with 0.0
    jbe .ground

.sky:
    ; t = direction.y (already in xmm4)
    ; return horizon * (1-t) + zenith * t
    ; compute (1 - t)
    movss xmm6, [const_1_0]
    subss xmm6, xmm4             ; xmm6 = 1.0 - t

    ; horizon_color * (1 - t)
    movss xmm0, [horizon_color_x]
    movss xmm1, [horizon_color_y]
    movss xmm2, [horizon_color_z]
    mulss xmm0, xmm6
    mulss xmm1, xmm6
    mulss xmm2, xmm6

    ; zenith_color * t
    movss xmm3, [zenith_color_x]
    mulss xmm3, xmm4
    addss xmm0, xmm3
    movss xmm3, [zenith_color_y]
    mulss xmm3, xmm4
    addss xmm1, xmm3
    movss xmm3, [zenith_color_z]
    mulss xmm3, xmm4
    addss xmm2, xmm3

    leave
    ret

.ground:
    ; t = -origin.y / direction.y
    movaps xmm6, xmm1            ; xmm6 = origin.y
    xorps xmm6, [sign_bit]       ; xmm6 = -origin.y
    divss xmm6, xmm4             ; xmm6 = t = -origin.y / direction.y

    ; hit_point = origin + direction * t
    ; hit_point.x = origin.x + direction.x * t
    movaps xmm7, xmm3            ; dir.x
    mulss xmm7, xmm6
    addss xmm0, xmm7             ; xmm0 = hit_point.x

    ; hit_point.z = origin.z + direction.z * t
    movaps xmm7, xmm5            ; dir.z
    mulss xmm7, xmm6
    addss xmm2, xmm7             ; xmm2 = hit_point.z

    ; x = (int)floorf(hit_point.x / 4.0)
    divss xmm0, [const_4_0]
    roundss xmm0, xmm0, 0x01     ; floor
    cvttss2si eax, xmm0

    ; z = (int)floorf(hit_point.z / 4.0)
    divss xmm2, [const_4_0]
    roundss xmm2, xmm2, 0x01     ; floor
    cvttss2si ecx, xmm2

    ; ((x + z) % 2 + 2) % 2 == 0 ?
    add eax, ecx
    and eax, 1                    ; equivalent to ((x+z) % 2 + 2) % 2 for checking even/odd
    jnz .checker_odd

.checker_even:
    movss xmm0, [ground_color_1_x]
    movss xmm1, [ground_color_1_y]
    movss xmm2, [ground_color_1_z]
    leave
    ret

.checker_odd:
    movss xmm0, [ground_color_2_x]
    movss xmm1, [ground_color_2_y]
    movss xmm2, [ground_color_2_z]
    leave
    ret

; vec3 reflect(vec3 origin, vec3 direction, uint64_t iterations)
; in:  xmm0/xmm1/xmm2 = origin.x, origin.y, origin.z
;      xmm3/xmm4/xmm5 = direction.x, direction.y, direction.z
;      rdi = iterations
; out: xmm0/xmm1/xmm2 = color
reflect:
    push rbp
    mov rbp, rsp
    sub rsp, 48

    ; save direction & iterations
    movss [rsp],    xmm3
    movss [rsp+4],  xmm4
    movss [rsp+8],  xmm5
    mov qword [rsp+32], rdi

    ; calculate intersection_point
    movss xmm6, [closest_t]
    
    movaps xmm7, xmm3
    mulss xmm7, xmm6
    addss xmm7, xmm0    ; xmm7 = ix

    movaps xmm8, xmm4
    mulss xmm8, xmm6
    addss xmm8, xmm1    ; xmm8 = iy

    movaps xmm9, xmm5
    mulss xmm9, xmm6
    addss xmm9, xmm2    ; xmm9 = iz

    ; save intersection_point to stack
    movss [rsp+16], xmm7
    movss [rsp+20], xmm8
    movss [rsp+24], xmm9

    ; load sphere ptr
    mov rax, [closest_i]
    mov rdx, 28
    mul rdx
    lea rcx, [rel spheres]
    add rcx, rax

    ; sub_vector(intersection_point, center)
    movaps xmm0, xmm7
    subss xmm0, [rcx + sphere.center_x]
    movaps xmm1, xmm8
    subss xmm1, [rcx + sphere.center_y]
    movaps xmm2, xmm9
    subss xmm2, [rcx + sphere.center_z]

    call normalize

    ; reload direction
    movss xmm3, [rsp]
    movss xmm4, [rsp+4]
    movss xmm5, [rsp+8]

    ; dot(direction, normal)
    movaps xmm6, xmm3
    mulss xmm6, xmm0
    movaps xmm7, xmm4
    mulss xmm7, xmm1
    addss xmm6, xmm7
    movaps xmm7, xmm5
    mulss xmm7, xmm2
    addss xmm6, xmm7     ; xmm6 = dot

    ; 2 * dot
    mulss xmm6, [const_2_0] ; xmm6 = 2 * dot

    ; normal * (2 * dot)
    mulss xmm0, xmm6
    mulss xmm1, xmm6
    mulss xmm2, xmm6

    ; direction - ...
    subss xmm3, xmm0
    subss xmm4, xmm1
    subss xmm5, xmm2

    ; normalize(new_direction)
    movaps xmm0, xmm3
    movaps xmm1, xmm4
    movaps xmm2, xmm5
    call normalize

    ; set up arguments for sample tailcall
    movaps xmm3, xmm0
    movaps xmm4, xmm1
    movaps xmm5, xmm2

    movss xmm0, [rsp+16]
    movss xmm1, [rsp+20]
    movss xmm2, [rsp+24]
    
    mov rdi, [rsp+32]

    add rsp, 48
    pop rbp
    jmp sample

; vec3 sample(vec3 origin, vec3 direction, uint64_t iterations)
; in:  xmm0/xmm1/xmm2 = origin
;      xmm3/xmm4/xmm5 = direction
;      rdi = iterations
; out: xmm0/xmm1/xmm2 = color
sample:
    push rbp
    mov rbp, rsp
    sub rsp, 32  ; save xmm0-xmm5 and rdi safely maintaining stack 16-byte align natively

    cmp rdi, 10      ; MAX_ITERATIONS
    jge .sky_direct

    ; save args securely mapping correctly
    mov qword [rsp+24], rdi
    movss [rsp], xmm0
    movss [rsp+4], xmm1
    movss [rsp+8], xmm2
    movss [rsp+12], xmm3
    movss [rsp+16], xmm4
    movss [rsp+20], xmm5

    call find_closest_sphere

    ; check if closest_i != -1
    mov rax, [closest_i]
    cmp rax, -1
    je .sky

    ; we hit a sphere. get pointer to it: spheres + (closest_i * 28)
    mov rdx, 28
    mul rdx            ; rax = closest_i * 28
    lea rcx, [rel spheres]
    add rcx, rax       ; rcx = spheres[closest_i]

    ; check reflective
    cmp byte [rcx + sphere.reflective], 0
    jne .reflect

    ; return sphere color
    movss xmm0, [rcx + sphere.color_x]
    movss xmm1, [rcx + sphere.color_y]
    movss xmm2, [rcx + sphere.color_z]
    jmp .done

.reflect:
    movss xmm0, [rsp]
    movss xmm1, [rsp+4]
    movss xmm2, [rsp+8]
    movss xmm3, [rsp+12]
    movss xmm4, [rsp+16]
    movss xmm5, [rsp+20]
    mov rdi, [rsp+24]
    inc rdi                 ; iterations + 1 passing directly down iteration depth
    add rsp, 32
    pop rbp
    jmp reflect

.sky:
    movss xmm0, [rsp]
    movss xmm1, [rsp+4]
    movss xmm2, [rsp+8]
    movss xmm3, [rsp+12]
    movss xmm4, [rsp+16]
    movss xmm5, [rsp+20]

.sky_direct:
    add rsp, 32
    pop rbp
    jmp sky_or_ground

.done:
    add rsp, 32
    pop rbp
    ret

; void render(uint8_t* buffer, uint64_t width, uint64_t height);
; rdi = uint8_t* buffer
; rsi = uint64_t width
; rdx = uint64_t height
render:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15

    ; save args in callee-saved registers
    mov r12, rdi          ; r12 = buffer
    mov r13, rsi          ; r13 = width
    mov r14, rdx          ; r14 = height

    ; origin = {0.0, 10.0, 0.0}
    ; we'll load these fresh before each sample call

    xor r15, r15          ; r15 = y = 0

.y_loop:
    cmp r15, r14
    jge .done

    xor rbx, rbx          ; rbx = x = 0

.x_loop:
    cmp rbx, r13
    jge .next_y

    ; --- compute xx = (float)x / width - 0.5 ---
    cvtsi2ss xmm0, rbx       ; xmm0 = (float)x
    cvtsi2ss xmm3, r13       ; xmm3 = (float)width
    divss xmm0, xmm3         ; xmm0 = x / width
    subss xmm0, [const_0_5]  ; xmm0 = xx

    ; --- compute yy = (float)(height - y) / height - 0.5 ---
    mov rax, r14
    sub rax, r15              ; rax = height - y
    cvtsi2ss xmm1, rax       ; xmm1 = (float)(height - y)
    cvtsi2ss xmm3, r14       ; xmm3 = (float)height
    divss xmm1, xmm3         ; xmm1 = (height - y) / height
    subss xmm1, [const_0_5]  ; xmm1 = yy

    ; --- direction = {xx, yy, 1.0} ---
    ; xmm0 = xx, xmm1 = yy already in place
    movss xmm2, [const_1_0]  ; xmm2 = 1.0

    ; --- direction = normalize(direction) ---
    call normalize

    ; save normalized direction to xmm3/4/5 for sample call
    movaps xmm3, xmm0
    movaps xmm4, xmm1
    movaps xmm5, xmm2

    ; load origin = {0.0, 10.0, 0.0}
    xorps xmm0, xmm0             ; origin.x = 0.0
    movss xmm1, [const_10_0]     ; origin.y = 10.0
    xorps xmm2, xmm2             ; origin.z = 0.0

    ; iteration = 0
    xor rdi, rdi

    call sample
    ; xmm0/1/2 = color.x/y/z (floats 0.0-1.0)

    ; --- convert to bytes and write to buffer ---
    ; index = (y * width + x) * 3
    mov rax, r15
    imul rax, r13             ; rax = y * width
    add rax, rbx              ; rax = y * width + x
    lea rax, [rax + rax*2]    ; rax = index * 3

    ; color.x * 255 -> byte
    mulss xmm0, [const_255]
    cvttss2si ecx, xmm0
    mov byte [r12 + rax], cl

    ; color.y * 255 -> byte
    mulss xmm1, [const_255]
    cvttss2si ecx, xmm1
    mov byte [r12 + rax + 1], cl

    ; color.z * 255 -> byte
    mulss xmm2, [const_255]
    cvttss2si ecx, xmm2
    mov byte [r12 + rax + 2], cl

    inc rbx
    jmp .x_loop

.next_y:
    inc r15
    jmp .y_loop

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; =============================================
section .data
    align 4
    const_0_01: dd 0.01
    const_0_5:  dd 0.5
    const_1_0:  dd 1.0
    const_2_0:  dd 2.0
    const_4_0:  dd 4.0
    const_10_0: dd 10.0
    const_255:  dd 255.0
    const_neg_1_0: dd -1.0
    const_1e9: dd 1.0e9

    ; sky colors
    horizon_color_x: dd 1.0
    horizon_color_y: dd 1.0
    horizon_color_z: dd 1.0
    zenith_color_x:  dd 0.0
    zenith_color_y:  dd 0.0
    zenith_color_z:  dd 1.0

    ; ground colors
    ground_color_1_x: dd 0.2
    ground_color_1_y: dd 0.2
    ground_color_1_z: dd 0.2
    ground_color_2_x: dd 0.8
    ground_color_2_y: dd 0.8
    ground_color_2_z: dd 0.8

    align 16
    sign_bit: dd 0x80000000, 0, 0, 0

    %include "spheres_asm.txt"

section .bss
    align 8
    closest_t: resd 1
    closest_i: resq 1
