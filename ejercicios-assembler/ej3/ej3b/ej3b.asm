extern strncmp
;########### SECCION DE DATOS
section .data
cadena_clt db "CLT",0
cadena_rbo db "RBO",0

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

global resolver_automaticamente

;void resolver_automaticamente(funcionCierraCasos* funcion, caso_t* arreglo_casos, caso_t* casos_a_revisar, int largo)
resolver_automaticamente:
    ;rdi = puntero a funcion a aplicar
    ;rsi = puntero a primer caso de arreglo_casos
    ;rdx = puntero a primer lugar de casos a revisar
    ;ecx = largo de arreglo casos

    push rbp
    mov rbp, rsp
    push r12
    push r13
    push r14
    push r15
    push rbx
    sub rsp, 8

    mov r12, rdi
    mov r13, rsi 
    mov r14, rdx 
    mov r15d, ecx

    xor rbx, rbx

    .ciclo:
    cmp rbx, r15
    je .fin 

    mov r8, rbx
    imul r8, CASO_SIZE ;indice*tamano struct
    add r8, r13 ; muevo puntero al  caso actual
    mov qword[rbp-48], r8 ;guardo en stack para qu sobreviva llamadas

    mov r9, [r8+CASO_USUARIO_OFFSET] ; me da en r9 puntero a usuario
    mov r10d, dword[r9 + USUARIO_NIVEL_OFFSET] ; queda nivel de usuario

    cmp r10d, 0 ;si el nivel es 0 se agrega a revision
    je .agregarARevision

    mov rdi, [rbp-48] ;muevo a rdi el puntero al caso actual

    call r12 ;llamo a funcion que me devuelve 16 bits en ax

    cmp ax, 1 ;si el res es 1
    je .marcarEstado1

    mov rdi, [rbp-48]  ;muevo el struct a comparar, ya apunta a la categoria
    
    mov rsi, cadena_clt 
    mov rdx, 4

    call strncmp ;me deja en rax 0 si son iguales

    cmp eax, 0
    je .marcarEstado2

    mov rdi, [rbp-48]
    mov rsi, cadena_rbo
    mov rdx, 4

    call strncmp 

    cmp eax, 0
    je .marcarEstado2 

    jmp .agregarARevision

    .marcarEstado1:
    mov r8, [rbp-48] ;obtengo puntero a caso_t
    mov word[r8 + CASO_ESTADO_OFFSET], 1 ;pongo el estado en 1
    jmp .siguiente

    .marcarEstado2:
    mov r8, [rbp-48]
    mov word[r8 + CASO_ESTADO_OFFSET],2
    jmp .siguiente

    .agregarARevision:
    mov r8, [r14]
    mov r8, [rbp-48]
    add r14, CASO_SIZE
    jmp .siguiente


    .siguiente: 
    inc rbx
    jmp .ciclo




.fin:

add rsp, 8
pop rbx
pop r15
pop r14
pop r13
pop r12
pop rbp


    ret
