extern malloc
extern strncmp

;########### SECCION DE DATOS
section .data
clt db "CLT",0
rbo db "RBO",0
ksc db "KSC",0
kdt db "KDT",0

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
ESTADISTICAS_RBO_OFFSET EQU 1
ESTADISTICAS_KSC_OFFSET EQU 2
ESTADISTICAS_KDT_OFFSET EQU 3
ESTADISTICAS_ESTADO0_OFFSET EQU 4
ESTADISTICAS_ESTADO1_OFFSET EQU 5
ESTADISTICAS_ESTADO2_OFFSET EQU 6
ESTADISTICAS_SIZE EQU 7

global calcular_estadisticas

;void calcular_estadisticas(caso_t* arreglo_casos, int largo, uint32_t usuario_id)
calcular_estadisticas:
;rdi= puntero a primer caso
;esi = largo de array
;edx = id usuario

push rbp
mov rbp, rsp
push r12
push r13
push r14
push r15
push rbx
sub rsp, 8

mov r12, rdi  ;puntero a primer caso
mov r13d, esi ;largo de array
mov r14d, edx ;id usuario

mov rdi, ESTADISTICAS_SIZE

call malloc

mov r15, rax ;guardo puntero a estadisticas

mov byte[r15+ESTADISTICAS_ESTADO0_OFFSET], 0
mov byte[r15+ESTADISTICAS_ESTADO1_OFFSET], 0
mov byte[r15+ESTADISTICAS_ESTADO2_OFFSET], 0
mov byte[r15+ESTADISTICAS_RBO_OFFSET], 0
mov byte[r15+ESTADISTICAS_KSC_OFFSET], 0
mov byte[r15+ESTADISTICAS_CLT_OFFSET], 0
mov byte[r15+ESTADISTICAS_KDT_OFFSET], 0

cmp r13d, 0
je .fin


xor rbx, rbx

cmp r14d, 0
je .cicloGeneral


.cicloUsuarioEspecifico: 
cmp rbx, r13
je .fin

mov r8, rbx
imul r8, CASO_SIZE
add r8, r12 ;tengo puntero a caso actual
mov qword[rbp-48], r8 ;guardo puntero a caso actual en la pila

mov r9, [r8 +CASO_USUARIO_OFFSET] ;tengo en r9 puntero a usuario
mov r10d, [r9 + USUARIO_ID_OFFSET] ;no hace falta offset pq es 0, pero es para mas claridad

cmp r10d, r14d 
jne .elegirSiguiente
jmp .contarEstadisticas


.cicloGeneral: 
cmp rbx, r13
je .fin

mov r8, rbx ;muevo indice a r8
imul r8, CASO_SIZE  ;indice*tamano caso
add r8, r12 ;tengo puntero a caso actual
mov qword[rbp-48], r8 ;guardo puntero a caso actual en la pila


.contarEstadisticas:
mov rdi, [rbp-48] ;muevo a rdi puntero a caso actual(ya apunta a categoria)
mov rsi, clt
mov rdx, 4

call strncmp ;me da en eax 0 si son iguales

cmp eax, 0
je .sumarCLT

mov rdi, [rbp-48]
mov rsi, rbo
mov rdx, 4

call strncmp

cmp eax, 0
je .sumarRBO

mov rdi, [rbp-48]
mov rsi, ksc
mov rdx, 4

call strncmp

cmp eax, 0
je .sumarKSC

mov rdi, [rbp-48]
mov rsi, kdt
mov rdx, 4

call strncmp

cmp eax, 0
jne .verificarEstados
jmp .sumarKDT


.sumarKDT:
add byte[r15+ESTADISTICAS_KDT_OFFSET], 1
jmp .verificarEstados

.sumarCLT:
add byte[r15+ESTADISTICAS_CLT_OFFSET], 1
jmp .verificarEstados

.sumarRBO:
add byte[r15+ESTADISTICAS_RBO_OFFSET], 1
jmp .verificarEstados

.sumarKSC:
add byte[r15+ESTADISTICAS_KSC_OFFSET],1

.verificarEstados:
mov r8, [rbp-48] ;recupero puntero a estado actual
mov r9w, word[r8+CASO_ESTADO_OFFSET] ;tengo estado del caso

cmp r9w, 0
je .sumarEstado0

cmp r9w, 1
je .sumarEstado1

add byte[r15+ESTADISTICAS_ESTADO2_OFFSET], 1
jmp .elegirSiguiente

.sumarEstado0: 
add byte[r15+ ESTADISTICAS_ESTADO0_OFFSET],1
jmp .elegirSiguiente

.sumarEstado1:
add byte[r15 + ESTADISTICAS_ESTADO1_OFFSET], 1
jmp .elegirSiguiente


.elegirSiguiente:
inc rbx
cmp r14d,0
je .cicloGeneral
jmp .cicloUsuarioEspecifico


.fin:
mov rax, r15
add rsp, 8
pop rbx
pop r15
pop r14
pop r13
pop r12
pop rbp


    ret
