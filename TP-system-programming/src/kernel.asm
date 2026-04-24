; ** por compatibilidad se omiten tildes **
; ==============================================================================
; TALLER System Programming - Arquitectura y Organizacion de Computadoras - FCEN
; ==============================================================================

%include "print.mac"

global start


; COMPLETAR - Agreguen declaraciones extern según vayan necesitando
extern A20_enable
extern print_text_rm 
extern C_FG_LIGHT_BLUE
extern GDT_DESC
extern print_text_pm
extern GDT_CODE_0_SEL
extern GDT_DATA_0_SEL
extern screen_draw_layout
extern IDT_DESC
extern idt_init
extern pic_reset
extern pic_enable
extern mmu_init_kernel_dir
extern mmu_init_task_dir
extern tss_init
extern tasks_screen_draw
extern sched_init
extern tasks_init


; COMPLETAR - Definan correctamente estas constantes cuando las necesiten
%define CS_RING_0_SEL 8 ; el primer selector es el nulo y c/ selector es 8 bytes
%define DS_RING_0_SEL 24 ; 0 a 8 nulo, 8 a 16 c0,16 a 24 c3,  
%define selector_idle (12 << 3)
%define selector_inicial (0xB << 3)
%define SET_BIT_DE_PAGINACION 0x80000000

%define INICIO_DE_LA_PILA 0x25000

BITS 16
;; Saltear seccion de datos
jmp start

;;
;; Seccion de datos.
;; -------------------------------------------------------------------------- ;;
start_rm_msg db     'Iniciando kernel en Modo Real'
start_rm_len equ    $ - start_rm_msg

start_pm_msg db     'Iniciando kernel en Modo Protegido'
start_pm_len equ    $ - start_pm_msg

;;
;; Seccion de código.
;; -------------------------------------------------------------------------- ;;

;; Punto de entrada del kernel.
BITS 16
start:
    ; ==============================
    ; ||  Salto a modo protegido  ||
    ; ==============================

    ; COMPLETAR - Deshabilitar interrupciones (Parte 1: Pasake a modo protegido)
    cli
    ; Cambiar modo de video a 80 X 50
    mov ax, 0003h
    int 10h ; set mode 03h
    xor bx, bx
    mov ax, 1112h
    int 10h ; load 8x8 font

    ; COMPLETAR - Imprimir mensaje de bienvenida - MODO REAL (Parte 1: Pasake a modo protegido)
    ; (revisar las funciones definidas en print.mac y los mensajes se encuentran en la
    ; sección de datos) 
    ;print_text_rm start_rm_msg, start_rm_len, C_FG_LIGHT_BLUE, 0,0
    print_text_rm start_rm_msg, start_rm_len, 0x9, 0,0
    ; COMPLETAR - Habilitar A20 (Parte 1: Pasake a modo protegido)
    ; (revisar las funciones definidas en a20.asm)
    call A20_enable

    ; COMPLETAR - los defines para la GDT en defines.h y las entradas de la GDT en gdt.c
    ; COMPLETAR - Cargar la GDT (Parte 1: Pasake a modo protegido)
    LGDT [GDT_DESC]
    ; COMPLETAR - Setear el bit PE del registro CR0 (Parte 1: Pasake a modo protegido)
    MOV eax, cr0
    OR eax, 1
    MOV cr0, eax
    ; COMPLETAR - Saltar a modo protegido (far jump) (Parte 1: Pasake a modo protegido)
    ; (recuerden que un far jmp se especifica como jmp CS_selector:address)
    ; Pueden usar la constante CS_RING_0_SEL definida en este archivo
    JMP CS_RING_0_SEL: modo_protegido ;es un jump far
BITS 32
modo_protegido:
    ; COMPLETAR (Parte 1: Pasake a modo protegido) - A partir de aca, todo el codigo se va a ejectutar en modo protegido
    ; Establecer selectores de segmentos DS, ES, GS, FS y SS en el segmento de datos de nivel 0
    ; Pueden usar la constante DS_RING_0_SEL definida en este archivo
    MOV ax, DS_RING_0_SEL; cargo en los 16 bits la dir del ds ya que los reg son de 16 bits
    MOV ds,ax
    MOV es,ax
    MOV gs,ax
    MOV fs,ax
    MOV ss,ax
    ; COMPLETAR - Establecer el tope y la base de la pila (Parte 1: Pasake a modo protegido)
    mov esp, INICIO_DE_LA_PILA
    mov ebp, INICIO_DE_LA_PILA; configuro ambos en misma direccion y defino etiq para declaratividad
    ; COMPLETAR - Imprimir mensaje de bienvenida - MODO PROTEGIDO (Parte 1: Pasake a modo protegido)
    print_text_pm start_pm_msg, start_pm_len, 0x9, 0,0
    ; COMPLETAR - Inicializar pantalla (Parte 1: Pasake a modo protegido)
    call screen_draw_layout
    ; ===================================
    ; ||     (Parte 3: Paginación)     ||
    ; ===================================

    ; COMPLETAR - los defines para la MMU en defines.h
    ; COMPLETAR - las funciones en mmu.c
    ; COMPLETAR - reemplazar la implementacion de la interrupcion 88 (ver comentarios en isr.asm)
    ; COMPLETAR - La rutina de atención del page fault en isr.asm
    ; COMPLETAR - Inicializar el directorio de paginas
    call mmu_init_kernel_dir

    ; COMPLETAR - Cargar directorio de paginas 
    mov cr3, eax

    ; COMPLETAR - Habilitar paginacion 
    mov eax, cr0
    or  eax, SET_BIT_DE_PAGINACION; setea bit 31 de cr0
    mov cr0, eax
  
    ; ========================
    ; ||  (Parte 4: Tareas) ||
    ; ========================

    ; COMPLETAR - reemplazar la implementacion de la interrupcion 88 (ver comentarios en isr.asm)
    ; COMPLETAR - las funciones en tss.c
    ; COMPLETAR - Inicializar tss
    call tss_init
    call tasks_screen_draw
    mov ax,selector_inicial
    LTR ax
     
    ; COMPLETAR - Inicializar el scheduler
    call sched_init
    ; COMPLETAR - Inicializar las tareas
    call tasks_init
    
    mov ax, 0x0800

    out 0x40, al

    rol ax, 8

    out 0x40, al

    ; ===================================
    ; ||   (Parte 2: Interrupciones)   ||
    ; ===================================

    ; COMPLETAR - las funciones en idt.c
    
    ; COMPLETAR - Inicializar y cargar la IDT
    call idt_init
    LIDT [IDT_DESC] 
    ; COMPLETAR - Reiniciar y habilitar el controlador de interrupciones (ver pic.c)
    call pic_reset
    call pic_enable
    ;sti; por sugerencia de mega dejamos que las active task idle
    ; COMPLETAR - Rutinas de atención de reloj, teclado, e interrupciones 88 y 89 (en isr.asm)
    ;int 88
    ;int 98
    
    
    ; COMPLETAR (Parte 4: Tareas)- Cargar tarea inicial

    ; COMPLETAR - Habilitar interrupciones (!! en etapas posteriores, evaluar si se debe comentar este código !!)
    ;sti ;esto puede que haya que comentarlo!! Misma razon que arriba 
    ; NOTA: Pueden chequear que las interrupciones funcionen forzando a que se
    ;       dispare alguna excepción (lo más sencillo es usar la instrucción
    ;       `int3`)
    ;int3

    ; COMPLETAR - Probar Sys_call (para etapas posteriores, comentar este código)

    ; COMPLETAR - Probar generar una excepción (para etapas posteriores, comentar este código)
    
    ; ========================
    ; ||  (Parte 4: Tareas)  ||
    ; ========================
    
    ; COMPLETAR - Inicializar el directorio de paginas de la tarea de prueba
    ;mov eax, 0x18000
    ;push eax
    ;call mmu_init_task_dir
    ;mov ebx,eax;ebx tiene la dir virtual
    ;pop eax
    ;mov eax,cr3
    ; COMPLETAR - Cargar directorio de paginas de la tarea
    ;mov cr3,ebx 
    ;mov dword [0x07000000],1; es la zona compartida, no me deja poner la etiqueta
    ;mov dword [0x07004000],2 esta rompe 
    ; COMPLETAR - Restaurar directorio de paginas del kernel
    ;mov cr3,eax
    ; COMPLETAR - Saltar a la primera tarea: Idle
    JMP selector_idle:0
    ; Ciclar infinitamente 
    mov eax, 0xFFFF
    mov ebx, 0xFFFF
    mov ecx, 0xFFFF
    mov edx, 0xFFFF
    jmp $

;; -------------------------------------------------------------------------- ;;

%include "a20.asm"
