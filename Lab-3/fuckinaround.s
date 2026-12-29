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
    movq $1, r8 # set sign flag to 1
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

.Pidone:
    movq %rsi, %rdi # rdi = string start
    call putText # append to out buffer
    addq $40, %rsp # restor rsp
    ret
