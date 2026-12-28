# [X] inImage
# [X] getInt
# [?] getText
# [X] getChar
# [X] getInPos
# [X] setInPos
# [X] outImage
# [] putInt
# [X] putText
# [] putChar
# [X] getOutPos
# [X] setOutPos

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
    cmp $0, (%rbx)
    je .PTloopDone
    cmp $MAXPOS, out_ptr
    jne .PTcontinue
    call outImage

.PTcontinue:
    mov out_ptr, %rcx
    mov (%rbx), %al # %al = *s (take one byte)
    mov %al, out_buf(%rcx) # out_buf[rcx] = al (put that shit in the outbuf on index al)
    inc out_ptr
    inc %rbx
    jmp .PTloop

.PTloopDone:
    mov out_ptr, %rcx
    mov $0, out_buf(%rcx)
    pop %rbx
    ret

.global getInt
# ==================================================
#   getInt:
#   rdi = input string
#   rbx = local copy of input string
#   rax = return
#   rsi = byte array index
#   ecx = flag if negative number, 0 = positive, 1 = negative
#   edx = temporary holder of knowledge
# ==================================================
getInt:
    pushq %rbx
    movq %rdi, %rbx
    mov $0, %rax
    mov $0, %rsi
    mov $0, %ecx
.GIskip:
    movzbl (%rbx,%rsi), %edx
    cmp $' ', %edx
    jne .GIsign
    inc %rsi
    jmp .GIskip

.GIsign:
    cmp $'-', %edx
    jne .GIloop
    inc %ecx
    inc %rsi

.GIloop:
    movzbl (%rbx,%rsi), %edx
    inc %rsi
    cmp $48, %edx
    jl .GIloopDone
    cmp $57, %edx
    jg .GIloopDone

    sub $'0', %edx
    imul $10, %rax
    add %edx, %rax

    jmp .GIloopDone

.GIloopDone:
    cmp $0, %ecx
    je .GIreturn
    neg %rax
.GIreturn:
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
setOutPos:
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
getOutPos:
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
    cmp $0, in_buf(%rsi)
    jne .GCcontinue
    call inImage

.GCcontinue:
    mov in_ptr, %rsi
    mov in_buf(%rsi), %rax
    inc in_ptr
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
    movzbl in_buf(%rcx), %r13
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
# ==================================================
.global putChar
putChar:
# ==================================================
#   putInt
# ==================================================
.global putInt
putInt:
