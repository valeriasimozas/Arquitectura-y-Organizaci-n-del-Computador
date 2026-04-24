/* ** por compatibilidad se omiten tildes **
================================================================================
 TRABAJO PRACTICO 3 - System Programming - ORGANIZACION DE COMPUTADOR II - FCEN
================================================================================

  Definicion de funciones del manejador de memoria
*/

#include "mmu.h"
#include "i386.h"

#include "kassert.h"

static pd_entry_t* kpd = (pd_entry_t*)KERNEL_PAGE_DIR;
static pt_entry_t* kpt = (pt_entry_t*)KERNEL_PAGE_TABLE_0;

static const uint32_t identity_mapping_end = 0x003FFFFF;
static const uint32_t user_memory_pool_end = 0x02FFFFFF;

static paddr_t next_free_kernel_page = 0x100000;
static paddr_t next_free_user_page = 0x400000;

/**
 * kmemset asigna el valor c a un rango de memoria interpretado
 * como un rango de bytes de largo n que comienza en s
 * @param s es el puntero al comienzo del rango de memoria
 * @param c es el valor a asignar en cada byte de s[0..n-1]
 * @param n es el tamaño en bytes a asignar
 * @return devuelve el puntero al rango modificado (alias de s)
*/
static inline void* kmemset(void* s, int c, size_t n) {
  uint8_t* dst = (uint8_t*)s;
  for (size_t i = 0; i < n; i++) {
    dst[i] = c;
  }
  return dst;
}

/**
 * zero_page limpia el contenido de una página que comienza en addr
 * @param addr es la dirección del comienzo de la página a limpiar
*/
static inline void zero_page(paddr_t addr) {
  kmemset((void*)addr, 0x00, PAGE_SIZE);
}


void mmu_init(void) {}


/**
 * mmu_next_free_kernel_page devuelve la dirección física de la próxima página de kernel disponible. 
 * Las páginas se obtienen en forma incremental, siendo la primera: next_free_kernel_page
 * @return devuelve la dirección de memoria de comienzo de la próxima página libre de kernel
 */
paddr_t mmu_next_free_kernel_page(void) {
  paddr_t pagina = next_free_kernel_page; 
  next_free_kernel_page += PAGE_SIZE;
  return pagina;
}

/**
 * mmu_next_free_user_page devuelve la dirección de la próxima página de usuarix disponible
 * @return devuelve la dirección de memoria de comienzo de la próxima página libre de usuarix
 */
paddr_t mmu_next_free_user_page(void) {
    paddr_t pagina = next_free_user_page; 
    next_free_user_page += PAGE_SIZE;
    return pagina;
}

/**
 * mmu_init_kernel_dir inicializa las estructuras de paginación vinculadas al kernel y
 * realiza el identity mapping
 * @return devuelve la dirección de memoria de la página donde se encuentra el directorio
 * de páginas usado por el kernel
 */
paddr_t mmu_init_kernel_dir(void) {
  //KERNEL_PAGE_DIR;
//KERNEL_PAGE_TABLE_0
//guardamos en kpd la direccion de la page table 0 del kernel. necesitamos solo 1 pq vamos a direccionar los primeros 4MB (0x0 a 0x003FFFFF)
//luego hay que mapear cada page table entry de page table 0 a una pagina(hay 1024 pte para mapear 4mb memoria, o sea 1 page table para mapear los 4mb )
  zero_page(kpd);
  zero_page(kpt);
  kpd->pt = KERNEL_PAGE_TABLE_0 >> 12; //k_p_t_0 = 0x00026000. en kpd->pt queremos tener los 20 bits altos en 0x26 de modo que cuando
   //se reconstruya con MMU se hace pde && 0xFFFFF000 quedando 0x00026000 
  kpd->attrs = MMU_P | MMU_W; //P=1, R/W = 1, U/S = 0
  pt_entry_t* ptentry = kpt;
  for(uint32_t i = 0;i <= identity_mapping_end;i+=PAGE_SIZE){ 
    ptentry->page = i >> 12; //guardamos los 20 bits altos de la pagina(page frame)
    ptentry->attrs = MMU_P | MMU_W;
    ptentry ++; //kpt es puntero a pte. si lo aumento apunta al proximo pte
  }
  return (paddr_t)KERNEL_PAGE_DIR;
  
}

/**
 * mmu_map_page agrega las entradas necesarias a las estructuras de paginación de modo de que
 * la dirección virtual virt se traduzca en la dirección física phy con los atributos definidos en attrs
 * @param cr3 el contenido que se ha de cargar en un registro CR3 al realizar la traducción
 * @param virt la dirección virtual que se ha de traducir en phy
 * @param phy la dirección física que debe ser accedida (dirección de destino)
 * @param attrs los atributos a asignar en la entrada de la tabla de páginas
 */
void mmu_map_page(uint32_t cr3, vaddr_t virt, paddr_t phy, uint32_t attrs) {
  pd_entry_t* pd=(pd_entry_t*)CR3_TO_PAGE_DIR(cr3); //direccion del page directory
  uint32_t pd_index = VIRT_PAGE_DIR(virt); //obtengo el indice del pd
  pd_entry_t* pde = &pd[pd_index]; // obtengo la entrada del pd
  if ((pde->attrs & 0x1) == 0) { //chequeo si no esta presente. en dado caso se asigna pagina nueva para page table
    uint32_t mascaraSiemprePrendido = 0x6;
    pde->attrs = attrs | mascaraSiemprePrendido;
    paddr_t pagina_para_pt = mmu_next_free_kernel_page();
    zero_page(pagina_para_pt);
    pde->pt = pagina_para_pt >>12; 
  }
  pt_entry_t* pt = (pt_entry_t*)MMU_ENTRY_PADDR(pde->pt); //obtengo page table asociada 
  pt_entry_t pte;  //creo la pte
  pte.page = phy >> 12; // le asigno a page la parte alta de la direccion fisica
  pte.attrs = attrs;
  uint32_t pt_index = VIRT_PAGE_TABLE(virt); //obtengo el indice de la pt
  pt[pt_index] = pte; //asigno en el indice la pte
  tlbflush();
}

/**
 * mmu_unmap_page elimina la entrada vinculada a la dirección virt en la tabla de páginas correspondiente
 * @param virt la dirección virtual que se ha de desvincular
 * @return la dirección física de la página desvinculada
 */
paddr_t mmu_unmap_page(uint32_t cr3, vaddr_t virt) {
pd_entry_t* pd = (pd_entry_t*)CR3_TO_PAGE_DIR(cr3);
uint32_t pd_index = VIRT_PAGE_DIR(virt);
pd_entry_t* pde = &pd[pd_index];
uint32_t pt_index = VIRT_PAGE_TABLE(virt);
pt_entry_t*pt = (pt_entry_t*)MMU_ENTRY_PADDR(pde->pt);
pt[pt_index].attrs&= ~MMU_P;
paddr_t direccion_pagina_desvinculada = MMU_ENTRY_PADDR(pt[pt_index].page);
//chequear si no hay entradas presentes se puede borrar, invalidar entrada en pd.
tlbflush();
return direccion_pagina_desvinculada;
}

#define DST_VIRT_PAGE 0xA00000
#define SRC_VIRT_PAGE 0xB00000

/**
 * copy_page copia el contenido de la página física localizada en la dirección src_addr a la página física ubicada en dst_addr
 * @param dst_addr la dirección a cuya página queremos copiar el contenido
 * @param src_addr la dirección de la página cuyo contenido queremos copiar
 *
 * Esta función mapea ambas páginas a las direcciones SRC_VIRT_PAGE y DST_VIRT_PAGE, respectivamente, realiza
 * la copia y luego desmapea las páginas. Usar la función rcr3 definida en i386.h para obtener el cr3 actual
 */
void copy_page(paddr_t dst_addr, paddr_t src_addr) {
  uint32_t cr3 = rcr3();
  mmu_map_page(cr3,DST_VIRT_PAGE,dst_addr,MMU_P | MMU_W);
  mmu_map_page(cr3,SRC_VIRT_PAGE,src_addr,MMU_P | MMU_W);
  uint32_t* src_virt = (uint32_t*)SRC_VIRT_PAGE; //obtengo puntero a la direccion virtual mapeada para a traves de ellas copiar en la memoria fisica
  uint32_t* dst_virt = (uint32_t*)DST_VIRT_PAGE;
  for (uint32_t i= 0; i<1024; i++) { dst_virt[i] = src_virt[i];} //itero por los 4096 bytes de las paginas
  mmu_unmap_page(cr3,SRC_VIRT_PAGE);
  mmu_unmap_page(cr3,DST_VIRT_PAGE);
}

 /**
 * mmu_init_task_dir inicializa las estructuras de paginación vinculadas a una tarea cuyo código se encuentra en la dirección phy_start
 * @pararm phy_start es la dirección donde comienzan las dos páginas de código de la tarea asociada a esta llamada
 * @return el contenido que se ha de cargar en un registro CR3 para la tarea asociada a esta llamada
 */
paddr_t mmu_init_task_dir(paddr_t phy_start) {
  uint32_t pageDirDeTarea = mmu_next_free_kernel_page();
  zero_page(pageDirDeTarea);
  pd_entry_t* kernel_pd = (pd_entry_t*)KERNEL_PAGE_DIR; 
  pd_entry_t* task_pd = (pd_entry_t*)pageDirDeTarea;
  task_pd[0] = kernel_pd[0]; //mapeamos la primer entrada del pd de tarea al kernel
  mmu_map_page(pageDirDeTarea,TASK_CODE_VIRTUAL,phy_start,MMU_P|MMU_U);
  mmu_map_page(pageDirDeTarea,TASK_CODE_VIRTUAL + PAGE_SIZE,phy_start + PAGE_SIZE,MMU_P|MMU_U);
  mmu_map_page(pageDirDeTarea,TASK_STACK_BASE - PAGE_SIZE,mmu_next_free_user_page(), MMU_P | MMU_W | MMU_U);
  mmu_map_page(pageDirDeTarea,TASK_SHARED_PAGE,SHARED, MMU_P |MMU_W |MMU_U);// agregamos el W para probar
  return pageDirDeTarea;
}

// COMPLETAR: devuelve true si se atendió el page fault y puede continuar la ejecución 
// y false si no se pudo atender
bool page_fault_handler(vaddr_t virt) {
  if((ON_DEMAND_MEM_START_VIRTUAL <= virt) && (virt <= ON_DEMAND_MEM_END_VIRTUAL)){
    print("Atendiendo page fault...", 0, 0, C_FG_WHITE | C_BG_BLACK);
    uint32_t cr3 = rcr3();
    mmu_map_page(cr3,virt,ON_DEMAND_MEM_START_PHYSICAL,MMU_P | MMU_W | MMU_U);
    return true;  
  }
  return false;
}
