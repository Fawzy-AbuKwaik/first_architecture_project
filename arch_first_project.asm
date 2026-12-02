.data 
    prompt: .asciiz "Enter input file name: "
    file_name: .space 256
    file_buffer: .space 4096
    err_msg: .asciiz "Error opening file.\n"

.text
.global main

main:
    # load the prompt message address and print it
    li $v0, 4
    la $a0, prompt
    syscall

    # read the file name
    li $v0, 8
    la $a0, file_name
    li $a1, 256
    syscall

    la $t2, file_name
    li $t0, 10

check_char:
    lb $t1, 0($t2)  # load current character of the file name
    beq $t1, $zero, done # stop if null terminator is reached
    beq $t1, $t0, replace
    addi $t2, $t2, 1  # move to the next character
    j check_char

replace:
    sb $zero, 0($t2)  # replace newline with null terminator

done:
    li $v0, 13          # syscall for opening a file
    la $a0, file_name   # load the address of the file name
    li $a1, 0           # read-only mode
    # li $a2, 0           # optional: file permissions (not needed for read-only)
    syscall

    bltz $v0, file_error  # if the file descriptor is negative, jump to error handling
    move $s0, $v0 # save the file descriptor in $s0
    j file_opened

file_error:
    li $v0, 4
    la $a0, err_msg
    syscall

file_opened:

