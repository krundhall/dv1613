# [X] inImage
# [] getInt
# [] getText
# [] getChar
# [] getInPos
# [] setInPos
# [X]outImage
# [] putInt
# [X] putText
# [] putChar
# [] getOutPos
# [] setOutPos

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
#   putText: %rdi = string
# ==================================================
putText:
    pushq %rbx
    movq %rdi, %rbx
.loop:
    cmp $0, (%rbx)
    je .loopDone
    cmp $MAXPOS, out_ptr
    jne .continue
    call outImage

.continue:
    mov out_ptr, %rcx
    mov (%rbx), %al # %al = *s (take one byte)
    mov %al, out_buf(%rcx) # out_buf[rcx] = al (put that shit in the outbuf on index al)
    inc out_ptr
    inc %rbx
    jmp .loop

.loopDone:
    mov out_ptr, %rcx
    mov $0, out_buf(%rcx)
    pop %rbx
    ret

.global getInt
# ==================================================
#   getInt: %rdi = string
#   rax = return
#   rdi = input string
#   rsi = byte array index
#   edx = temporary holder of knowledge
#   ecx = flag if negative number, 0 = positive, 1 = negative
#   "  548 X"
# ==================================================
getInt:
    pushq %rbx
    movq %rdi, %rbx
    mov $0, %rax
    mov $0, %rsi
    mov $0, %ecx
.skip:
    movzbl (%rbx,%rsi), %edx
    cmp $' ', %edx
    jne .sign
    inc %rsi
    jmp .skip

.sign:
    cmp $'-', %edx
    jne .loop
    inc %ecx
    inc %rsi

.loop:
    movzbl (%rbx,%rsi), %edx
    inc %rsi
    cmp $48, %edx
    jl done
    cmp $57, %edx
    jg done

    sub $'0', %edx
    imul $10, %rax
    add %edx, %rax

    jmp .loop

.loopDone:
    cmp $0, %ecx
    je return
    neg %rax
.return:
    ret
