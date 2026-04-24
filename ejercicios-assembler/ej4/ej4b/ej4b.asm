extern strcmp
global invocar_habilidad

; Completar las definiciones o borrarlas (en este ejercicio NO serán revisadas por el ABI enforcer)
DIRENTRY_NAME_OFFSET EQU 0
DIRENTRY_PTR_OFFSET EQU 16
DIRENTRY_SIZE EQU 24

FANTASTRUCO_DIR_OFFSET EQU 0
FANTASTRUCO_ENTRIES_OFFSET EQU 8
FANTASTRUCO_ARCHETYPE_OFFSET EQU 16
FANTASTRUCO_FACEUP_OFFSET EQU 24
FANTASTRUCO_SIZE EQU 32

section .rodata
; Acá se pueden poner todas las máscaras y datos que necesiten para el ejercicio

section .text

; void invocar_habilidad(void* carta, char* habilidad);
invocar_habilidad:
	; Te recomendamos llenar una tablita acá con cada parámetro y su
	; ubicación según la convención de llamada. Prestá atención a qué
	; valores son de 64 bits y qué valores son de 32 bits o 8 bits.
	;
	; rdi = void*    card ; puntero a la carta
	; rsi = char*    habilidad ; puntero al string

	push rbp
	mov rbp, rsp
	push r12
	push r13
	push r14
	push r15
	push rbx
	sub rsp, 8

	mov qword[rbp-8], rdi ;puntero a carta actual
	mov r13, rsi ;nombre de habilidad

	mov r9, qword[rbp-8]
	mov r15, [r9 +FANTASTRUCO_DIR_OFFSET] ;me traigo a r15 los 8 bytes del directorio, ahora tengo en r15 puntero a puntero
	cmp r15, 0
	je .buscarEnArquetipo

	xor rbx, rbx
	
	movzx r12, word[r9 + FANTASTRUCO_ENTRIES_OFFSET] ;guardo en r9 la cantidad de dirs que tiene la carta

	.ciclo:
	cmp rbx, r12
	je .buscarEnArquetipo
	mov r14, [r15 + rbx*8] ;r15 es un puntero a un puntero. haciendo esto, obtengo puntero de dir actual en r14
	mov rdi, r14 ;muevo a rdi para el call (estoy apuntando al nombre de la habilidad)
	mov rsi, r13 ;muevo para el call

	call strcmp ;verifica si los nombres coinciden

	cmp eax, 0
	je .invocar
 
	inc rbx
	jmp .ciclo

	.buscarEnArquetipo:
	mov r9, qword[rbp-8]
	mov rdi, [r9 + FANTASTRUCO_ARCHETYPE_OFFSET] ;obtengo puntero a archetipo
	cmp rdi, 0
	je .fin
	mov rsi, r13 
	call invocar_habilidad
	jmp .fin   ; SALTO IMPORTANTE!!!! La funcion cuando vuelve, sigue la ejecucion asi que se seguiria a invocar. 

	.invocar:
	mov rdi, qword[rbp-8] ;tengo puntero a carta a la que aplicarle la habilidad
	mov rdx, [r14 + DIRENTRY_PTR_OFFSET] ;obtengo puntero a funcion a invocar

	call rdx ;llamo a la funcion
	

	.fin:
	add rsp, 8
	pop rbx
	pop r15
	pop r14
	pop r13
	pop r12
	pop rbp
	ret ;No te olvides el ret!
