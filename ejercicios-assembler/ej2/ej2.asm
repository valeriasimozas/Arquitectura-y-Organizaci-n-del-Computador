extern malloc
extern free
extern strncpy

section .rodata
; Acá se pueden poner todas las máscaras y datos que necesiten para el ejercicio

section .text
; Marca un ejercicio como aún no completado (esto hace que no corran sus tests)
FALSE EQU 0
; Marca un ejercicio como hecho
TRUE  EQU 1

; Marca el ejercicio 1A como hecho (`true`) o pendiente (`false`).
;
; Funciones a implementar:
;   - optimizar
global EJERCICIO_2A_HECHO
EJERCICIO_2A_HECHO: db TRUE
; Cambiar por `TRUE` para correr los tests.

; Marca el ejercicio 1B como hecho (`true`) o pendiente (`false`).
;
; Funciones a implementar:
;   - contarCombustibleAsignado
global EJERCICIO_2B_HECHO
EJERCICIO_2B_HECHO: db TRUE
; Cambiar por `TRUE` para correr los tests.

; Marca el ejercicio 1C como hecho (`true`) o pendiente (`false`).
;
; Funciones a implementar:
;   - modificarUnidad
global EJERCICIO_2C_HECHO
EJERCICIO_2C_HECHO: db TRUE ; Cambiar por `TRUE` para correr los tests.

;########### ESTOS SON LOS OFFSETS Y TAMAÑO DE LOS STRUCTS
; Completar las definiciones (serán revisadas por ABI enforcer):
ATTACKUNIT_CLASE EQU 0
ATTACKUNIT_COMBUSTIBLE EQU 12
ATTACKUNIT_REFERENCES EQU 14
ATTACKUNIT_SIZE EQU 16

global optimizar
optimizar:
	; Te recomendamos llenar una tablita acá con cada parámetro y su
	; ubicación según la convención de llamada. Prestá atención a qué
	; valores son de 64 bits y qué valores son de 32 bits o 8 bits.
	;
	; rdi = mapa_t           mapa
	; rsi = attackunit_t*    compartida
	; rdx = uint32_t*        fun_hash(attackunit_t*)

	push rbp
	mov rbp, rsp
	push r12
	push r13
	push r14
	push r15
	push rbx
	sub rsp, 8

	mov r12, rdi ; en r12 hay puntero a primera posicion del mapa
	mov r13, rsi ; en r13 hay puntero a compartida(attack unit)
	mov r14, rdx ; en r14 hay puntero a funcion hash que recibe puntero a attack unit

	mov rdi, r13 ;muevo a rdi puntero a compartida
	call r14 ;llamo a r14 para obtener el hash de compartida en rax

	mov r15d, eax ; guardo el hash en r15

	mov rbx, 255*255 ;guardo el tamano maximo 255*255

	.ciclo:
	cmp rbx, 0
	je .fin
	mov rdi, [r12] ;obtengo posicion actual del mapa
	cmp rdi, 0
	je .siguiente_elem
	cmp rdi, r13 ;comparo a ver si se trata del mismo element
	je .siguiente_elem
	call r14 ;obtengo hash de posicion actual en rax
	cmp r15d, eax ; comparo los hashes
	je .igual_hash

	.siguiente_elem:
	add r12,8
	dec rbx
	jmp .ciclo

	.igual_hash:
	mov rdi, [r12]   ;guardo la instancia anterior(puntero a attack unit)
    mov [r12], r13                     ; reemplazo por compartida
    add byte [r13+ATTACKUNIT_REFERENCES], 1 ;sumo 1 a las referencias
	sub byte [rdi+ATTACKUNIT_REFERENCES], 1   ;resto 1 a las referencias de la instancia anterior
	cmp byte[rdi+ATTACKUNIT_REFERENCES], 0  ;comparo el byte de references anterior con 0(si ya no tiene mas referencias)
	je .liberar_memoria
    jmp .siguiente_elem

	.liberar_memoria:
	call free
	jmp .siguiente_elem
	
	.fin:
	add rsp,8
	pop rbx
	pop r15
	pop r14
	pop r13
	pop r12
	pop rbp
	ret

global contarCombustibleAsignado
contarCombustibleAsignado:
	; rdi = mapa_t           mapa
	; rsi = uint16_t*        fun_combustible(char*)
	push rbp
	mov rbp, rsp
	push r12
	push r13
	push r14
	push r15
	push rbx
	sub rsp, 8

	mov r12, rdi ;puntero a primera posicion del mapa
	mov r13, rsi ;puntero a funcion combustible devuelve 16 bits
	mov r14, 255*255

	xor r15, r15 ;contador de combustible de reserva
	xor rbx, rbx ;iterador

	.ciclo:
	cmp rbx, r14  ;si es igual a 255*255
	je .fin 
	mov rdi, [r12 +rbx*8] ;tengo en rdi puntero al attack unit actual (apunta a la clase por ser primer elem. Sino
	;tendria que hacer lea rdi, [rdi + offset_campo]) o hacer mov rdi, [r12+rbx*8] y add rdi, offset_campo\
	;me quedaria puntero al campo. para acceder hago [rdi]

	cmp rdi, 0 ;si apunta a null
	je .siguiente
	call r13 ;me da en ax la cantidad base de combustible de la clase
	xor r9,r9
	mov r8, [r12+rbx*8] ;muevo a r8 el puntero al attack unit actual
	mov r9w, word[r8+ATTACKUNIT_COMBUSTIBLE] ;obtengo combustible del attack unit
	cmp r9w, ax ;comparo combustible actual con combustible base
	ja .tiene_mas_combustible_que_el_base
	jmp .siguiente

	.tiene_mas_combustible_que_el_base:
	sub r9w, ax ;obtengo la diferencia
	add r15d, r9d ;sumo a la parte de 32 bits
	jmp .siguiente

	.siguiente:
	inc rbx
	jmp .ciclo

	.fin:
	mov eax, r15d
	add rsp, 8
	pop rbx
	pop r15
	pop r14
	pop r13
	pop r12
	pop rbp
	ret

global modificarUnidad
modificarUnidad:
	; rdi = mapa_t           mapa
	; sil  = uint8_t          x
	; dl  = uint8_t          y
	; rcx = void*            fun_modificar(attackunit_t*)
	push rbp
	mov rbp, rsp
	push r12 
	push r13
	push r14
	push r15
	push rbx
	sub rsp, 8 

	mov r12, rdi ;puntero a primera posicion del mapa
	mov r15, rcx ;puntero a funcion modificar

	movzx r14, sil  ;paso x a r8
	imul r14, 255 ;multiplico por 255
	movzx r9, dl
	add r14, r9 ; hago x*255 + y
	imul r14, 8 ; hago (x*255+y)*8; lo que me dara el puntero en [x][y]

	mov rbx, [r12 + r14] ;obtengo mapa[x][y] (puntero a attack unit)
	cmp rbx, 0 ;si es null salto a fin
	je .fin

	cmp byte[rbx + ATTACKUNIT_REFERENCES], 1 ;si tiene una sola referencia
	je .unicaReferencia ;aplico directamente

	sub byte[rbx + ATTACKUNIT_REFERENCES], 1 ;si tiene mas de una, resto 1 referencia

	mov rdi, ATTACKUNIT_SIZE ;hago espacio para el tamano de attack unit

	call malloc ;me da en rax puntero a direccion con espacio para attack unit

	mov rdi, rax ;muevo puntero destino de strncpy
	mov rsi, rbx ;muevo puntero origen de strcpy
	mov rdx, 11 ;muevo longitud a copiar

	call strncpy ; copia char clase, me da en rax puntero a attack unit de malloc

	mov r8w, word[rbx + ATTACKUNIT_COMBUSTIBLE] ;copio a r8 el combustible original
	mov word[rax + ATTACKUNIT_COMBUSTIBLE], r8w ;le asigno al attack unit nuevo el combustible

	mov byte[rax + ATTACKUNIT_REFERENCES], 1 ;le asigno 1 referencia
	
	mov rdi, rax   ;pongo en rdi puntero de attack unit para el call de la funcion
	mov r13, rax ;tengo puntero a attack unit de malloc

	call r15 ;es void, no me da nada

	mov qword[r12 + r14], r13 ;muevo a mapa[x][y] el puntero de malloc (reemplazo el anterior)

	jmp .fin
	
	.unicaReferencia:
	mov rdi, rbx  ;le paso a la funcion el puntero al attack unit
	call r15

	.fin:
	add rsp, 8
	pop rbx
	pop r15
	pop r14
	pop r13 
	pop r12
	pop rbp

	ret
