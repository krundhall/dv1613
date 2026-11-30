// Proposed stack base addresses
.equ SVC_MODE_STACK_BASE, 0x3FFFFFFF - 3 // set SVC stack to top of DDR3 memory
.equ IRQ_MODE_STACK_BASE, 0xFFFFFFFF - 3 // set IRQ stack to A9 onchip memory

// GIC Base addresses
.equ GIC_CPU_INTERFACE_BASE, 0xFFFEC100
.equ GIC_DISTRIBUTOR_BASE, 0xFFFED000

.equ LEDS_BASE, 0xff200000
.equ SWITCH_BASE, 0xff200040
.equ SEV_DISP_BASE, 0xff200020
.equ SEV_DISP_BASE2, 0xff200030

.equ UART_CON, 0xff201000
.equ UART_DATA_REGISTER, 0xff201000
.equ UART_CONTROL_REGISTER, 0xff201004

.equ PUSH_BUTTON_BASE, 0xff200050

.data
SEG_TABLE:
    .byte 0b0111111 //0
    .byte 0b0000110 //1
    .byte 0b1011011 //2
    .byte 0b1001111 //3
    .byte 0b1100110 //4
    .byte 0b1101101 //5
    .byte 0b1111101 //6
    .byte 0b0000111 //7
    .byte 0b1111111 //8
    .byte 0b1100111 //9

    .byte 0b1110111 //a
    .byte 0b1111100 //b
    .byte 0b0111001 //c
    .byte 0b1011110 //d
    .byte 0b1111001 //e
    .byte 0b1110001 //f

counter:
    .word 0

.text
.org 0x00  // Address of interrupt vector
    B _start    // reset vector
    B SERVICE_UND // undefined instruction vector
    B SERVICE_SVC // software interrrupt (supervisor call) vector
    B SERVICE_ABT_INST // aborted prefetch vector
    B SERVICE_ABT_DATA // aborted data vector
    .word 0 // unused vector
    B SERVICE_IRQ // IRQ interrupt vector
    B SERVICE_FIQ // FIQ interrupt vector

/*******************************************************************
    HELP FUNCTION!
    --------------
Configures the Generic Interrupt Controller (GIC)

Arguments:
    R0: Interrupt ID
*******************************************************************/
CONFIG_GIC:
    PUSH {LR}
    /* To configure a specific interrupt ID:
    * 1. set the target to cpu0 in the ICDIPTRn register
    * 2. enable the interrupt in the ICDISERn register */
    /* CONFIG_INTERRUPT (int_ID (R0), CPU_target (R1)); */
    MOV R1, #1 // this field is a bit-mask; bit 0 targets cpu0
    BL CONFIG_INTERRUPT
    /* configure the GIC CPU Interface */
    LDR R0, =GIC_CPU_INTERFACE_BASE // base address of CPU Interface, 0xFFFEC100
    /* Set Interrupt Priority Mask Register (ICCPMR) */
    LDR R1, =0xFFFF // enable interrupts of all priorities levels
    STR R1, [R0, #0x04]
    /* Set the enable bit in the CPU Interface Control Register (ICCICR).
    * This allows interrupts to be forwarded to the CPU(s) */
    MOV R1, #1
    STR R1, [R0]
    /* Set the enable bit in the Distributor Control Register (ICDDCR).
    * This enables forwarding of interrupts to the CPU Interface(s) */
    LDR R0, =GIC_DISTRIBUTOR_BASE   // 0xFFFED000
    STR R1, [R0]
    POP {PC}


/*********************************************************************
    HELP FUNCTION!
    --------------
Configure registers in the GIC for an individual Interrupt ID.

We configure only the Interrupt Set Enable Registers (ICDISERn) and
Interrupt Processor Target Registers (ICDIPTRn). The default (reset)
values are used for other registers in the GIC.

Arguments:
    R0 = Interrupt ID, N
    R1 = CPU target
*********************************************************************/
CONFIG_INTERRUPT:
    PUSH {R4-R5, LR}
    /* Configure Interrupt Set-Enable Registers (ICDISERn).
     * reg_offset = (integer_div(N / 32) * 4
     * value = 1 << (N mod 32) */
    LSR R4, R0, #3 // calculate reg_offset
    BIC R4, R4, #3 // R4 = reg_offset
    LDR R2, =0xFFFED100 // Base address of ICDISERn
    ADD R4, R2, R4 // R4 = address of ICDISER
    AND R2, R0, #0x1F // N mod 32
    MOV R5, #1 // enable
    LSL R2, R5, R2 // R2 = value
    /* Using the register address in R4 and the value in R2 set the
     * correct bit in the GIC register */
    LDR R3, [R4] // read current register value
    ORR R3, R3, R2 // set the enable bit
    STR R3, [R4] // store the new register value
    /* Configure Interrupt Processor Targets Register (ICDIPTRn)
     * reg_offset = integer_div(N / 4) * 4
     * index = N mod 4 */
    BIC R4, R0, #3 // R4 = reg_offset
    LDR R2, =0xFFFED800 // Base address of ICDIPTRn
    ADD R4, R2, R4 // R4 = word address of ICDIPTR
    AND R2, R0, #0x3 // N mod 4
    ADD R4, R2, R4 // R4 = byte address in ICDIPTR
    /* Using register address in R4 and the value in R2 write to
     * (only) the appropriate byte */
    STRB R1, [R4]
    POP {R4-R5, PC}


.global _start

_start:
	/* 1. Set up stack pointers for IRQ mode and SVC mode */
	MSR CPSR_c, #0b11010010
	LDR sp, =IRQ_MODE_STACK_BASE
	
	MSR CPSR, #0b11010011
	LDR sp, =SVC_MODE_STACK_BASE
	
	/* 2. Configure the Generic Interrupt Controller (GIC). Use the given help function CONFIG_GIC! */
    // R0: The Interrupt ID to enable (only one supported for now)
    MOV R0, #73
    BL CONFIG_GIC // configure the ARM GIC
	
	/* 3. Configure the I/O device */
	LDR r0, =PUSH_BUTTON_BASE
	MOV r1, #0b11
	STR r1, [r0, #0x8]
	
	/* 4. Change to supervisor mode (already in) */
	
	/* 5. Enable processor interrupts (IRQ) */
	MSR CPSR_c, #0b01010011 // IRQ unmasked, MODE = SVC
	
	BL draw
	
read:
    BL read_uart
    CMP r0, #'w'
    BLEQ counter_up
    CMP r0, #'s'
    BLEQ counter_down
    BL draw
    B read

draw:
    LDR r0, =SEV_DISP_BASE
    LDR r1, =counter
    LDR r2, =SEG_TABLE

    LDR r3, [r1]
    AND r1, r3, #15

    LDRB r1, [r2, r1]
    STR r1, [r0]
    BX lr

read_uart:
    LDR r1, =UART_CON
poll_loop:
    LDR r2, [r1]
    TST r2, #0x8000 //is bit 15 set?
    BEQ poll_loop

    AND r0, r2, #0xFF
    BX lr

counter_up:
    push {LR}
    LDR r0, =counter
    LDR r1, [r0]
    ADD r1, r1, #1
    STR r1, [r0]
	BL draw
    POP {PC}
counter_down:
    push {LR}
    LDR r0, =counter
    LDR r1, [r0]
    SUB r1, r1, #1
    STR r1, [r0]
	BL draw
    POP {PC}
   
SERVICE_IRQ:
	PUSH {R0-R7, LR}
	/* 1. Read and acknowledge the interrupt at the GIC. GIC returns interrupt ID */ 
	LDR r4, =GIC_CPU_INTERFACE_BASE
	LDR r5, [r4, #0x0C] // read current interrupt id from ICCIAR
    /*  2. */
CHECK_BUTTON_INTERRUPT:
    CMP r5, #73 //compare the interrupt id to the push button id
	BNE SERVICE_IRQ_DONE
    /* 3. Handle the specific device interrupt
        4. Acknowledge the specific device interrupt
    
     */
	BL BUTTON_INTERRUPT_HANDLER

SERVICE_IRQ_DONE:
    STR R5, [R4,#0x10]
    POP {R0-R7,LR}
    SUBS PC, LR, #4

BUTTON_INTERRUPT_HANDLER:
    PUSH {LR}
    LDR r0, =PUSH_BUTTON_BASE
    LDR r1, [r0]
    LDR r1,[r0,#0xC]
    STR r1,[r0,#0xC]

    CMP r1,#0x1
    BLEQ counter_up
    CMP r1,#0x2
    BLEQ counter_down
    
    POP {PC}

  /* Undefined instructions */
SERVICE_UND:
    B SERVICE_UND
    /* Software interrupts */
SERVICE_SVC:
    B SERVICE_SVC
    /* Aborted data reads */
SERVICE_ABT_DATA:
    B SERVICE_ABT_DATA
    /* Aborted instruction fetch */
SERVICE_ABT_INST:
    B SERVICE_ABT_INST
    /* FIQ */
SERVICE_FIQ:
    B SERVICE_FIQ
    
_halt:
    B _halt 