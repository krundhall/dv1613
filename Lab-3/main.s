# [X] inImage
# [X] getInt
# [?] getText /// ? = size alloc
# [X] getChar
# [X] getInPos
# [X] setInPos
# [X] outImage
# [X] putInt
# [X] putText
# [X] putChar
# [X] getOutPos
# [X] setOutPos

# TODO KOLLA PÅ SUFFIXER NÅGOT ÄR GIGA COOKED RN

.equ BUFSIZE, 256 # total buff in and out in bytes
.equ MAXPOS, BUFSIZE-1 # highest valid buffer index

.data
in_buf: .space BUFSIZE # 8 bytes av in buffer
in_ptr: .space 8

out_buf: .space BUFSIZE
out_ptr: .space 8

# rdi, rsi, rdx, return = rax
# %al is lowest 8 bytes of rax

.text
.global inImage
# ==================================================
#   inImage: Reads a line from stdin into buffer
#   rdi = address buffer
#   rsi = size of buffer
#   rdx = where in stdin to read
#   rcx = 0
# ==================================================
inImage:
    mov $in_buf, %rdi       # param 1 (address to buffer)
    mov $BUFSIZE, %rsi      # param 2 (sizeof(buffer))
    mov stdin, %rdx         # param 3 (where to read)
    pushq $0
    call fgets
    popq %rcx
    movq $0, in_ptr # reset ptr
    ret

.global outImage
# ==================================================
#   outImage:
#   rdi = out buffer address
#   rcx = 0
# ==================================================
outImage:
    mov $out_buf, %rdi
    pushq $0
    call puts
    popq %rcx
    movq $0, out_ptr # reset ptr
    movb $0, out_buf
    ret

.global putText
# ==================================================
#   putText:
#   rdi = input string
#   rbx = local copy of input string
#   rcx = loading of 'out_ptr' used for indexing
# ==================================================
putText:
    pushq %rbx
    movq %rdi, %rbx
.PTloop:
    cmpb $0, (%rbx)
    je .PTloopDone
    cmpq $MAXPOS, out_ptr
    jne .PTcontinue
    call outImage

.PTcontinue:
    mov out_ptr, %rcx
    mov (%rbx), %al # %al = *s (take one byte)
    mov %al, out_buf(%rcx) # out_buf[rcx] = al (put that shit in the outbuf on index al)
    incq out_ptr
    inc %rbx
    jmp .PTloop

.PTloopDone:
    mov out_ptr, %rcx
    movb $0, out_buf(%rcx)
    pop %rbx
    ret

.global getInt
# ==================================================
#   getInt:
#   rdi = -
#   rbx = local copy of input string
#   rax = return
#   rsi = byte array index
#   ecx = flag if negative number, 0 = positive, 1 = negative
#   rdx = temporary holder of knowledge
# ==================================================
getInt:
    pushq %rbx
    mov $0, %rax
    mov $0, %ecx
    mov in_ptr, %rsi
    mov $0, %rdx
.GIskip:
    movzb in_buf(%rsi), %rdx
    cmp $' ', %rdx
    jne .GIsign
    inc %rsi
    jmp .GIskip

.GIsign:
    cmp $'-', %rdx
    jne .GIloop
    inc %ecx
    inc %rsi
.GIloop:
    movzb in_buf(%rsi), %rdx
    cmp $48, %rdx
    jl .GIloopDone
    cmp $57, %rdx
    jg .GIloopDone
    inc %rsi

    sub $'0', %rdx
    imul $10, %rax
    add %rdx, %rax

    jmp .GIloop

.GIloopDone:
    cmp $0, %ecx
    je .GIreturn
    neg %rax
.GIreturn:
    popq %rbx
    movq %rsi, in_ptr
    ret

.global setOutPos
# ==================================================
#   setOutPos
#   rdi = input
#   rax = local copy of input
# ==================================================
setOutPos:
    mov %rdi, %rax
    cmpq $0, %rax
    jge .SOhigh
    xorq %rax, %rax
    jmp .SOstore
.SOhigh:
    cmpq $MAXPOS, %rax
    jle .SOstore
    movq $MAXPOS, %rax

.SOstore:
    movq %rax, out_ptr
    ret

.global getOutPos
# ==================================================
#   getOutPos
#   rax = out buffer position
# ==================================================
getOutPos:
    movq out_ptr, %rax
    ret

.global setInPos
# ==================================================
#   setInPos
#   rdi = input
#   rax = local copy of input
# ==================================================
setInPos:
    mov %rdi, %rax
    cmpq $0, %rax
    jge .SIhigh
    xorq %rax, %rax
    jmp .SIstore
.SIhigh:
    cmpq $MAXPOS, %rax
    jle .SIstore
    movq $MAXPOS, %rax

.SIstore:
    movq %rax, in_ptr
    ret

.global getInPos
# ==================================================
#   getInPos
#   rax = in buffer position
# ==================================================
getInPos:
    movq in_ptr, %rax
    ret

# ==================================================
#   getChar
#   rax = read character
#   rsi = input buffer pointer
# ==================================================
.global getChar
getChar:
    push %r10 # align
    mov in_ptr, %rsi
    cmpb $0, in_buf(%rsi)
    jne .GCcontinue
    call inImage

.GCcontinue:
    mov in_ptr, %rsi
    mov in_buf(%rsi), %rax
    incq in_ptr
    pop %r10
    ret

# ==================================================
#   getText
#   rdi = callers buffer = %rbx
#   rsi = n = %r12
#   rcx = in_ptr, indexing
#   rax = return amount of characters written
#   r13 = temporary holder of knowledge
# ==================================================
.global getText
getText:
    pushq %rbx
    pushq %r12
    pushq %r13

    movq %rdi, %rbx
    movq %rsi, %r12
    movq in_ptr, %rcx
    cmpb $0, in_buf(%rcx)
    jne .GTprepare
    call inImage

.GTprepare:
    movq in_ptr, %rcx
    xorq %rax, %rax # count = 0

.GTcontinue:
    cmpq %r12, %rax
    je .GTdone
    movzb in_buf(%rcx), %r13
    cmpb $0, %r13b
    je .GTdone
    movb %r13b, (%rbx,%rax) # their_buf[rcx] = %r13
    inc %rcx
    inc %rax
    jmp .GTcontinue

.GTdone:
    movb $0, (%rbx,%rax) # terminate the string
    movq %rcx, in_ptr

    popq %r13
    popq %r12
    popq %rbx
    ret

# ==================================================
#   putChar
#   rdi = %dil (8 bit of rdi) = input char
#   rsi = %sil (8 bit of rsi)
#   rbx = local copy of char


# rsi	esi	si	sil	Arg 2; string source
# rdi	edi	di	dil	Arg 1; string destination

# ==================================================
.global putChar
putChar:
    pushq %rbx
    movq %rdi, %rbx
    movq out_ptr, %rcx

    cmpq $MAXPOS, %rcx
    jb .PCcontinue
    call outImage

.PCcontinue:
    movq out_ptr, %rcx
    movb %bl, out_buf(%rcx) # out_buf[rcx] = al
    incq %rcx
    movq %rcx, out_ptr

.PCdone:
    popq %rbx
    movb $0, out_buf(%rcx) # null terminate
    incq %rcx
    ret


# ==================================================
#   putInt
#   rdi = int to be put in out buf! : ^)
#   r10 = negative flag
# ==================================================
.global putInt
putInt:
    pushq %rbp
    movq %rsp,%rbp
    subq $40, %rsp # 32byte digit buffer + 8 alignment

    movq %rdi, %rax # rax = number
    leaq 31(%rsp), %rsi # rsi = end of buffer
    movb $0,(%rsi) # null terminate End of Buffer
    xorq %r8, %r8 # sign flag = 0

    testq %rax, %rax # rax negative ?
    jns .PIpos # is it signed ?
    movq $1, %r8 # set sign flag to 1
    negq %rax

.PIpos:
    movq $10, %r9 # divisior gonna need it later

.PIloop:
    xorq %rdx, %rdx # clear rdx
    divq %r9
    addb $'0', %dl # digit ascii
    decq %rsi # move back
    movb %dl, (%rsi)
    testq %rax,%rax # = 0?
    jnz .PIloop # not zero ? -> next digit

    testq %r8, %r8 # ZF = 1 om R8 == R8
    jz .PIdone
    decq %rsi # make room för -
    movb $'-', (%rsi) # store '-'

.PIdone:
    movq %rsi, %rdi # rdi = string start
    call putText # append to out buffer
    addq $40, %rsp # restor rsp
    popq %rbp
    ret
