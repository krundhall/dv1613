.text
.global readInt

# rdi, rsi, rdx, return = rax
# rdi = input string
# rsi = index
# rdx = load and operate
# rax = building the final integer

readInt:
    mov $0, %eax
    mov $0, %esi
    mov $0, %ecx
skip:
    movzbl (%rdi, %rsi), %edx
    cmp $' ', %edx
    jne sign
    inc %esi
    jmp skip

sign:
    cmp $'-', %edx
    jne loop
    inc %ecx
    inc %esi

loop:
    movzbl (%rdi, %rsi), %edx
    inc %esi
    cmp $48, %edx
    jl done
    cmp $57, %edx
    jg done

    sub $'0', %edx
    imul $10, %eax
    add %edx, %eax

    jmp loop

done:
    cmp $0, %ecx
    je return
    neg %eax

return:
    ret
