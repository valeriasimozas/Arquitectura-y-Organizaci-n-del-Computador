extern malloc

;########### SECCION DE DATOS
section .data

;########### SECCION DE TEXTO (PROGRAMA)
section .text

; Completar las definiciones (serán revisadas por ABI enforcer):
USUARIO_ID_OFFSET EQU 0
USUARIO_NIVEL_OFFSET EQU 4
USUARIO_SIZE EQU 8

CASO_CATEGORIA_OFFSET EQU 0
CASO_ESTADO_OFFSET EQU 4
CASO_USUARIO_OFFSET EQU 8
CASO_SIZE EQU 16

SEGMENTACION_CASOS0_OFFSET EQU 0
SEGMENTACION_CASOS1_OFFSET EQU 8
SEGMENTACION_CASOS2_OFFSET EQU 16
SEGMENTACION_SIZE EQU 24

ESTADISTICAS_CLT_OFFSET EQU 0
ESTADISTICAS_RBO_OFFSET EQU 0
ESTADISTICAS_KSC_OFFSET EQU 0
ESTADISTICAS_KDT_OFFSET EQU 0
ESTADISTICAS_ESTADO0_OFFSET EQU 0
ESTADISTICAS_ESTADO1_OFFSET EQU 0
ESTADISTICAS_ESTADO2_OFFSET EQU 0
ESTADISTICAS_SIZE EQU 0

;segmentacion_t* segmentar_casos(caso_t* arreglo_casos, int largo)
global segmentar_casos
segmentar_casos:
    push rbp
    mov rbp, rsp
    push r12
    push r13
    push r14
    push rbx
    sub rsp, 32

    mov r12, rdi      ; puntero a arreglo casos
    mov r13d, esi     ; largo del arreglo

    ; malloc para segmentacion_t
    mov rdi, SEGMENTACION_SIZE
    call malloc
    mov rbx, rax      ; rbx = segmentacion_t*

    cmp r13d, 0
    jne .mallocNivel0
    mov qword[rbx + SEGMENTACION_CASOS0_OFFSET], 0
    mov qword[rbx + SEGMENTACION_CASOS1_OFFSET], 0
    mov qword[rbx + SEGMENTACION_CASOS2_OFFSET], 0
    jmp .fin
    

    .mallocNivel0:
    mov rdi, r12
    mov esi, r13d
    mov edx, 0
    call contar_casos_por_nivel
    cmp eax, 0
    je .segmentacionCaso0NULL
    mov edi, eax
    imul edi, CASO_SIZE
    call malloc
    mov qword [rbx + SEGMENTACION_CASOS0_OFFSET], rax
    mov qword [rbp-40], rax
    jmp .mallocNivel1

    .segmentacionCaso0NULL:
    mov qword[rbx + SEGMENTACION_CASOS0_OFFSET], 0

    .mallocNivel1:
    mov rdi, r12
    mov esi, r13d
    mov edx, 1
    call contar_casos_por_nivel
    cmp eax, 0
    je .segmentacionCaso1NULL
    mov edi, eax
    imul edi, CASO_SIZE
    call malloc
    mov qword [rbx + SEGMENTACION_CASOS1_OFFSET], rax
    mov qword [rbp-48], rax
    jmp .mallocNivel2

    .segmentacionCaso1NULL:
    mov qword[rbx + SEGMENTACION_CASOS1_OFFSET], 0

    .mallocNivel2:
    mov rdi, r12
    mov esi, r13d
    mov edx, 2
    call contar_casos_por_nivel
    cmp eax, 0
    je .segmentacionCaso2NULL
    mov edi, eax
    imul edi, CASO_SIZE
    call malloc
    mov qword [rbx + SEGMENTACION_CASOS2_OFFSET], rax
    mov qword [rbp-56], rax
    jmp .casos

    .segmentacionCaso2NULL:
    mov qword[rbx + SEGMENTACION_CASOS2_OFFSET], 0

    .casos:
    xor r14, r14      ; indice casos

.ciclo:
    cmp r14, r13
    je .fin

    mov rcx, r14
    imul rcx, CASO_SIZE ;indice*tamano caso
    add rcx, r12      ; rcx = r12 + indice*tamano caso, apuntando a caso actual

    mov r8, rcx
    ; obtener puntero a usuario
    mov r9, [r8 + CASO_USUARIO_OFFSET]  ; r9 = puntero a usuario
    mov r10d, [r9 + USUARIO_NIVEL_OFFSET] ; r10d = usuario->nivel

    cmp r10d, 0
    je .nivel0
    cmp r10d, 1
    je .nivel1

    ; nivel 2
    mov r9, qword [rbp-56]  ; puntero actual nivel 2

    ; copiar categoria (3 bytes)
    mov al, [r8 + CASO_CATEGORIA_OFFSET]
    mov byte[r9 + CASO_CATEGORIA_OFFSET], al
    mov al, [r8 + CASO_CATEGORIA_OFFSET + 1]
    mov byte[r9 + CASO_CATEGORIA_OFFSET + 1], al
    mov al, [r8 + CASO_CATEGORIA_OFFSET + 2]
    mov byte[r9 + CASO_CATEGORIA_OFFSET + 2], al

    ; copiar estado
    mov ax, [r8 + CASO_ESTADO_OFFSET]
    mov word[r9 + CASO_ESTADO_OFFSET], ax

    ; copiar puntero a usuario
    mov rax, [r8 + CASO_USUARIO_OFFSET]
    mov qword[r9 + CASO_USUARIO_OFFSET], rax

    add qword [rbp-56], CASO_SIZE
    jmp .siguiente

.nivel0:
    mov r9, qword [rbp-40]  ; puntero actual nivel 0

    mov al, [r8 + CASO_CATEGORIA_OFFSET]
    mov byte[r9 + CASO_CATEGORIA_OFFSET], al
    mov al, [r8 + CASO_CATEGORIA_OFFSET + 1]
    mov byte[r9 + CASO_CATEGORIA_OFFSET + 1], al
    mov al, [r8 + CASO_CATEGORIA_OFFSET + 2]
    mov byte[r9 + CASO_CATEGORIA_OFFSET + 2], al

    mov ax, [r8 + CASO_ESTADO_OFFSET]
    mov word[r9 + CASO_ESTADO_OFFSET], ax

    mov rax, [r8 + CASO_USUARIO_OFFSET]
    mov qword[r9 + CASO_USUARIO_OFFSET], rax

    add qword [rbp-40], CASO_SIZE
    jmp .siguiente

.nivel1:
    mov r9, qword [rbp-48]  ; puntero actual nivel 1

    mov al, [r8 + CASO_CATEGORIA_OFFSET]
    mov byte[r9 + CASO_CATEGORIA_OFFSET], al
    mov al, [r8 + CASO_CATEGORIA_OFFSET + 1]
    mov byte[r9 + CASO_CATEGORIA_OFFSET + 1], al
    mov al, [r8 + CASO_CATEGORIA_OFFSET + 2]
    mov byte[r9 + CASO_CATEGORIA_OFFSET + 2], al

    mov ax, [r8 + CASO_ESTADO_OFFSET]
    mov word[r9 + CASO_ESTADO_OFFSET], ax

    mov rax, [r8 + CASO_USUARIO_OFFSET]
    mov qword[r9 + CASO_USUARIO_OFFSET], rax

    add qword [rbp-48], CASO_SIZE
    jmp .siguiente

.siguiente:
    inc r14
    jmp .ciclo

.fin:
    add rsp, 32
    mov rax, rbx
    pop rbx
    pop r14
    pop r13
    pop r12
    pop rbp
    ret



global contar_casos_por_nivel
contar_casos_por_nivel:
;rdi: puntero a arreglo_casos
;esi:largo del arreglo
;edx; nivel a contar

push rbp
mov rbp, rsp

xor r8,r8
xor rax, rax

.ciclo:
cmp r8, rsi  ; si indice == largo
je .fin

mov r10, r8
imul r10, CASO_SIZE  ;indice * tamano caso
add r10, rdi             ; direccion + indice *tamano casos. apunta al caso actual

mov r9, [r10 + CASO_USUARIO_OFFSET]   ; r9 = puntero a usuario
mov ecx, [r9 + USUARIO_NIVEL_OFFSET] ; ecx = nivel usuario

cmp ecx, edx ;comparo el nivel del usuario del caso con nivel pasado por parametro
je .sumarNivel

inc r8
jmp .ciclo

.sumarNivel:
inc eax
inc r8
jmp .ciclo

.fin:
pop rbp
ret