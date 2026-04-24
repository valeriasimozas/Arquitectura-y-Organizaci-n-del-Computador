extern malloc
extern sleep
extern wakeup
extern create_dir_entry

section .rodata
; Acá se pueden poner todas las máscaras y datos que necesiten para el ejercicio
sleep_name: DB "sleep", 0
wakeup_name: DB "wakeup", 0

section .text
; Marca un ejercicio como aún no completado (esto hace que no corran sus tests)
FALSE EQU 0
; Marca un ejercicio como hecho
TRUE  EQU 1

; Marca el ejercicio 1A como hecho (`true`) o pendiente (`false`).
;
; Funciones a implementar:
;   - init_fantastruco_dir
global EJERCICIO_1A_HECHO
EJERCICIO_1A_HECHO: db TRUE ; Cambiar por `TRUE` para correr los tests.

; Marca el ejercicio 1B como hecho (`true`) o pendiente (`false`).
;
; Funciones a implementar:
;   - summon_fantastruco
global EJERCICIO_1B_HECHO
EJERCICIO_1B_HECHO: db TRUE ; Cambiar por `TRUE` para correr los tests.

;########### ESTOS SON LOS OFFSETS Y TAMAÑO DE LOS STRUCTS
; Completar las definiciones (serán revisadas por ABI enforcer):
DIRENTRY_NAME_OFFSET EQU 0
DIRENTRY_PTR_OFFSET EQU 16
DIRENTRY_SIZE EQU 24

FANTASTRUCO_DIR_OFFSET EQU 0
FANTASTRUCO_ENTRIES_OFFSET EQU 8
FANTASTRUCO_ARCHETYPE_OFFSET EQU 16
FANTASTRUCO_FACEUP_OFFSET EQU 24
FANTASTRUCO_SIZE EQU 32

; void init_fantastruco_dir(fantastruco_t* card);
global init_fantastruco_dir
init_fantastruco_dir:
	; Te recomendamos llenar una tablita acá con cada parámetro y su
	; ubicación según la convención de llamada. Prestá atención a qué
	; valores son de 64 bits y qué valores son de 32 bits o 8 bits.
	;
	; rdi = fantastruco_t*     card  puntero a la carta

	push rbp
	mov rbp, rsp
	push r12
	push r13
	push r14
	sub rsp, 8

	mov r12, rdi ;tengo puntero a la carta

	mov rdi, sleep_name  ;puntero a "sleep"
	mov rsi, sleep ;puntero a funcion sleep

	call create_dir_entry ;me da en rax puntero a directory_entry_t

	mov r13, rax ;guardo en r13 puntero a sleep

	mov rdi, wakeup_name ;puntero a "wake up"
	mov rsi, wakeup ;puntero a funcion wakeup

	call create_dir_entry ;da en rax puntero a directory_entry_t

	mov r14, rax ;tengo en r14 puntero a wakeup

	mov rdi, 16

	call malloc ;en rax malloc tamano 16 para 2 punteros  (tambien puedo intentar hacer lea
	;de el puntero a sleep y a los siguientes 8 bytes cargarle wakeup) ??

	mov qword[rax], r13
	mov qword[rax+8], r14 ;guardo segidos dos punteros a directory entry

	mov qword[r12 + FANTASTRUCO_DIR_OFFSET], rax ;pongo en dir puntero a los directory entry
	mov word[r12 + FANTASTRUCO_ENTRIES_OFFSET], 2

	add rsp,8
	pop r14
	pop r13
	pop r12
	pop rbp

	ret ;No te olvides el ret!

; fantastruco_t* summon_fantastruco();
global summon_fantastruco
summon_fantastruco:
	; Esta función no recibe parámetros
	push rbp
	mov rbp, rsp
	push r12
	sub rsp, 8


	mov rdi, FANTASTRUCO_SIZE

	call malloc ;tengo puntero a retornar
	mov r12, rax

	mov rdi, rax

	call init_fantastruco_dir ;me hace dir y dir entries

	mov byte[r12 + FANTASTRUCO_FACEUP_OFFSET], 1
	mov qword[r12 + FANTASTRUCO_ARCHETYPE_OFFSET], 0

	mov rax, r12
	add rsp, 8
	pop r12
	pop rbp
	ret ;No te olvides el ret!
