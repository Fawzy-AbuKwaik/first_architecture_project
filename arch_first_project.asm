.data 
    prompt: .asciiz "Enter input file name: "
    file_name: .space 256
    file_buffer: .space 4096
    err_msg: .asciiz "Error opening file.\n"
    success_msg: .asciiz "File read successfully.\n"
    empty_msg: .asciiz "File is empty.\n"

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

    # move $t0, $v0        # save the file descriptor in $t0
    # li $v0, 1
    # move $a0, $t0
    # syscall

    bltz $v0, file_error  # if the file descriptor is negative, jump to error handling
    move $s0, $v0 # save the file descriptor in $s0
    j file_opened

file_error:
    li $v0, 4
    la $a0, err_msg
    syscall

    li $v0, 10          # syscall for exit
    syscall

file_opened:
    li $v0, 14         # syscall for reading from a file
    move $a0, $s0      # file descriptor
    la $a1, file_buffer # buffer to store the read data
    li $a2, 4095       # number of bytes to read 
    syscall

    bltz $v0, read_error  # if the number of bytes read is negative, jump to error handling
    beqz $v0, empty_file  # if no bytes were read, jump to empty file handling

    move $t3, $v0        # save the number of bytes read in $t3
    la $t4, file_buffer   # load the address of the buffer
    addu $t4, $t4, $t3      # move the pointer to the end of the read data
    sb $zero, 0($t4)      # null-terminate the string "...\0"

    li $v0, 4          # syscall for printing a read file content
    la $a0, file_buffer # load the address of the buffer
    syscall

    li $v0, 4
    la $a0, success_msg
    syscall

    li $v0, 16 # syscall for closing a file
    move $a0, $s0
    syscall

    li $v0, 10          # syscall for exit
    syscall

read_error:
    li $v0, 4
    la $a0, err_msg
    syscall

    li $v0, 10          # syscall for exit
    syscall
    
empty_file:
    li $v0, 4
    la $a0, empty_msg
    syscall

    li $v0, 10          # syscall for exit
    syscall


