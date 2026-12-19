.data 
    prompt: .asciiz "\nEnter input file name: "
    file_name: .space 256
    file_buffer: .space 4096
    err_msg: .asciiz "\nError opening file.\n"
    success_loaded_msg: .asciiz "\nFile loaded successfully.\n"
    success_read_msg: .asciiz "\nFile read successfully.\n"
    empty_msg: .asciiz "\nFile is empty.\n"
    .align 2 # align the next data on a word boundary
    number: .space 80 #array of 20 integers, each integer is 4 bytes
    max_size_msg: .asciiz "\nError: More than 20 integers are not allowed.\n"
    invalid_char_msg: .asciiz "\nError: Invalid character found.\n"
    overflow_msg: .asciiz "\nError: Integer overflow occurred.\n"
    missing_target_msg: .asciiz "\nError: Missing target.\n"
    no_array_msg: .asciiz "\nError: No integers found in the file.\n"
    .align 3
    negSuf: .space 168 # 21 integers, each one is 8 bytes
    .align 3
    posSuf: .space 168
    .align 2
    chosen: .space 80 # # Selection flags: 1 = included, 0 = excluded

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
    la $a0, success_loaded_msg
    syscall

    li $v0, 16 # syscall for closing a file
    move $a0, $s0
    syscall

    j load_convert_to_integer

read_error:
    li $v0, 4
    la $a0, err_msg
    syscall

    li $v0, 16 # syscall for closing a file
    move $a0, $s0
    syscall

    li $v0, 10          # syscall for exit
    syscall
    
empty_file:
    li $v0, 4
    la $a0, empty_msg
    syscall

    li $v0, 16 # syscall for closing a file
    move $a0, $s0
    syscall

    li $v0, 10          # syscall for exit
    syscall

load_convert_to_integer:
    la $t0, file_buffer  # load the address of the buffer
    li $t2, 10          # load the ASCII value of newline character
    li $t3, 32          # load the ASCII value of space character
    li $t4, 10          # load the base for multiplication (10 for decimal)
    li $t5, 0           # initialize the integer value to 0
    la $t6, number       # load the address of the number array
    li $t7, 0           # initialize the flag = 0 target not stored 
    li $t8, 0          # initialize the flag = 0 no digit has been read yet
    li $t9, 13          # load the ASCII value of carriage return character(in windows, CRLF (Carriage Return + Line Feed) (\r\n))
    li $s2, 0          # initialize the flag = 0 positive number
    li $s3, 0         # array size counter

convert_to_integer:    
    lb $t1, 0($t0)      # load the first character of the string
    beqz $t1, done_conversion # if the character is null terminator, we are done   
    beq $t1, $t2, separator  # if the character is newline, skip it
    beq $t1, $t3, separator  # if the character is space, skip it
    beq $t1, $t9, separator  # if the character is carriage return, skip it
    beq $t1, 45, negative_number  # if the character is '-', set the flag for negative number
    addi $t1, $t1, -48      # convert ASCII character to integer
    bgt $t1, 9, invalid_char # if the character is not a digit, jump to invalid_char
    bltz $t1, invalid_char  # if the character is not a digit,
    bltz $t5, overflow_error # if the current number is negative, check for overflow
    blt $t5, 214748364, safe_state # check for overflow before multiplication
    bge $t5, 214748364, overflow_check # if the current number is equal to 214748364, check for overflow

safe_state:
    mul $t5, $t5, $t4      # multiply the current number by 10
    add $t5, $t5, $t1      # add the current digit to the total
    li $t8, 1           # set the flag to indicate that a digit has been read
    addi $t0, $t0, 1       # move to the next character
    j convert_to_integer

separator:
    # Here you can implement the logic to handle separators (space or newline)
    
    beqz $t8, reset_number  # if no digit has been read, reset the number (double spaces)
    beqz $s2, positive_numbers  # if the number is positive, store it
    subu $t5, $zero, $t5  # convert the number to negative

positive_numbers: 
    beqz $t7, store_target  # if the target has not been stored, store it
    
    # If the target has already been stored, we can store the current integer value in the number array
    bge $s3, 20, max_array_size  # if the array size reaches 20, print a message and exit
    sw $t5, 0($t6)      # store the current integer value in the number array
    addi $t6, $t6, 4    # move to the next integer position in the array
    addi $s3, $s3, 1      # increment the array size counter
    j reset_number

store_target:
    move $s1, $t5      # save the current integer value in $s1
    li $t7, 1           # set the flag to indicate that a target has been stored
    
reset_number:
    li $t5,0 
    li $s2, 0
    li $t8, 0           # reset the flag to indicate that no digit has been read yet
    addi $t0, $t0, 1
    j convert_to_integer

negative_number:
    bnez $t8, invalid_char  # reject '-' if it appears after a digit "8-4"
    bnez $s2, invalid_char  # reject '-' if it appears after another '---'
    li $s2, 1           # set the flag to indicate that the number is negative
    addi $t0, $t0, 1      # move to the next character
    lb $t1, 0($t0)      # load the first character of the string
    bgt $t1, 57, invalid_char # if the character is not a digit, jump to invalid_char
    blt $t1, 48, invalid_char  # if the character is not a digit,
    j convert_to_integer

done_conversion:
    # If the last integer value has not been stored, store it in the number array
    beqz $t8, no_pending_number  # if no digit has been read, skip storing the last integer
    
    beqz $s2, final_sign_done # if the number is positive, store it
    subu $t5, $zero, $t5  # convert the number to negative

final_sign_done:    
    beqz $t7, save_last_target  # if the target has not been stored, store it
    
    bge $s3, 20, max_array_size  # if the array size reaches 20, print a message and exit
    sw $t5, 0($t6)      # store the current integer value in the number array
    addi $s3, $s3, 1     # increment the array size counter
    
    j no_pending_number

# if file contain just the target
save_last_target:
    move $s1, $t5      # save the current integer value in $s1
    li $t7, 1           # set the flag to indicate that a target has been stored
    j no_pending_number

max_array_size:
    li $v0, 4
    la $a0, max_size_msg
    syscall
    j parsing_finished

invalid_char:
    li $v0, 4
    la $a0, invalid_char_msg
    syscall
    j parsing_finished

overflow_check: # $t5 <= 2147483647
    beq $s2, 1, negative_overflow_check  # if the number is negative, check for negative overflow
    bgt $t1, 7, overflow_error  # if the current digit is greater than 7, it will cause overflow
    bgt $t5, 214748364, overflow_error  # if the current number is greater than 214748364, it will cause overflow
    mul $t5, $t5, $t4      # multiply the current number by 10
    add $t5, $t5, $t1      # add the current digit to the total
    li $t8, 1           # set the flag to indicate that a digit has been read
    addi $t0, $t0, 1       # move to the next character
    j convert_to_integer

negative_overflow_check: # $t5 >= -2147483648
    bgt $t1, 8, overflow_error  # if the current digit is greater than 8, it will cause overflow
    bgt $t5, 214748364, overflow_error  # if the current number is greater than 214748364, it will cause overflow
    mul $t5, $t5, $t4      # multiply the current number by 10
    addu $t5, $t5, $t1      # add the current digit to the total
    li $t8, 1           # set the flag to indicate that a digit has been read
    addi $t0, $t0, 1       # move to the next character
    j convert_to_integer

overflow_error:
    li $v0, 4
    la $a0, overflow_msg
    syscall
    j parsing_finished 

# no target or empty array
no_pending_number:
    beqz $t7, missing_target  # if the target has not been stored, we are done
    beqz $s3, no_array # if the array is empty, we are done
    j read_successfully

missing_target:
    li $v0, 4
    la $a0, missing_target_msg
    syscall
    j parsing_finished

no_array:
    li $v0, 4
    la $a0, no_array_msg
    syscall
    j parsing_finished

read_successfully:
    li $v0, 4
    la $a0, success_read_msg
    syscall

    jal build_bounds #  jump and link
    jal precheck

    j parsing_finished

parsing_finished:
    li $v0, 10          # syscall for exit
    syscall

build_bounds:

    # load last index address
    la $t0, negSuf
    la $t1, posSuf
    sll $t2, $s3, 3
    addu $t3, $t0, $t2
    addu $t4, $t1, $t2

    # store 0 in the last index 
    sw $zero, 4($t3)
    sw $zero, 0($t3)
  
    sw $zero, 4($t4)
    sw $zero, 0($t4)

    addi $t5, $s3, -1
    
build_bounds_loop:
    bltz $t5, build_bounds_done # array is finished
    la $t6, number
    sll $t7, $t5, 2
    addu $t8, $t7, $t6
    lw $t8, 0($t8)

    lw $t0, 4($t3)
    lw $t1, 0($t3)
    lw $t2, 4($t4)
    lw $t6, 0($t4)

    #sign extension
    sra $t9, $t8, 31

    bltz $t8, load_to_negSuf 
    bgez $t8, load_to_posSuf
    

load_to_negSuf:   
    addu $t8, $t8, $t0
    # if $t8 less than $t0 then exist carry
    sltu $t0, $t8, $t0
    addu $t1, $t1, $t9
    addu $t1, $t1, $t0

    addiu $t3, $t3, -8
    sw $t8, 4($t3)
    sw $t1, 0($t3)

    addiu $t4, $t4, -8
    sw $t2, 4($t4)
    sw $t6, 0($t4)
    j next_iteration
  
load_to_posSuf:
    addu $t8, $t8, $t2
    # if $t8 less than $t0 then exist carry
    sltu $t2, $t8, $t2
    addu $t6, $t6, $t9
    addu $t6, $t6, $t2
    
    addiu $t4, $t4, -8
    sw $t8, 4($t4)
    sw $t6, 0($t4)

    addiu $t3, $t3, -8
    sw $t0, 4($t3)
    sw $t1, 0($t3)
    j next_iteration

next_iteration:
    addi $t5, $t5, -1
    j build_bounds_loop

build_bounds_done:
    jr $ra # retuturn into linked address

# load negSuf[0] and posSuf[0] then compare them with target
precheck:
    la $t0, negSuf
    la $t1, posSuf
    lw $t2, 0($t0)
    lw $t3, 4($t0)
    lw $t4, 0($t1)
    lw $t5, 4($t1)

    # sign extension for target
    move $t6, $s1
    sra $t7, $s1, 31

    # If Target High < negSuf High, no subset can reach the target
    slt $v0, $t7, $t2
    bnez $v0, no_solution

    # If Target High > negSuf High, check positive
    slt $v0, $t2, $t7
    bnez $v0, check_positive_bound

    # If Target High = negSuf High, check low
    j check_low_nigative_digits
    
check_low_nigative_digits:
    # If Target low > negSuf low, no subset can reach the target (2's complement)
    sltu $v0, $t6, $t3
    bnez $v0, no_solution
    j check_positive_bound

check_positive_bound:
    # If Target High > posSuf High, no subset can reach the target
    slt $v0, $t4, $t7
    bnez $v0, no_solution

    # If Target High < posSuf High, search subset
    slt $v0, $t7, $t4
    bnez $v0, search_subset

    # If Target High = posSuf High, check low
    j check_low_positive_digits

check_low_positive_digits:
    # If Target low > posSuf low, no subset can reach the target
    sltu $v0, $t5, $t6
    bnez $v0, no_solution
    j search_subset

# strarting search subset
search_subset:
    la $t0, number
    li $t1, 0
    j initialize_chosen

# Example: chosen = [0,1,0,0] means only the second element is selected
# intialize chosen = [0,0,0,0]
initialize_chosen:
    bge $t1, $s3, initialize_chosen_done # read all index is done
    sll $t4, $t1, 2
    la $t5, chosen
    addu $t5, $t5, $t4
    sw $zero, 0($t5)

    addiu $t1, $t1, 1
    j initialize_chosen

initialize_chosen_done:  
    la $t0, number
    li $t1, 0
    j single_element_loop


single_element_loop:
    bge $t1, $s3, total_sum_check # if no element equals target calculate summation
    lw $t2, 0($t0)
    beq $t2, $s1, set_chosen # set if target = number[$t0]

    addiu $t1, $t1, 1 # next index of chosen
    addiu $t0, $t0, 4 # next address of number array
    j single_element_loop 

set_chosen:
    sll $t4, $t1, 2 # Offset = index * 4 bytes
    la $t5, chosen
    addu $t5, $t5, $t4
    li $t6, 1
    sw $t6, 0($t5)

    li $v0, 1 # find subset
    jr $ra 

total_sum_check:
    la $t0, number
    li $t1, 0

    move $t3, $zero       # Sum Low 32 bits
    move $t4, $zero       # Sum High 32 bits

total_sum_loop:
    bge $t1, $s3, total_sum_done
    lw $t2, 0($t0) # Load the current array element
    sra $t5, $t2, 31 # Sign-extend current element to 64 bits
    move $t7, $t3 # Save old low word

    # 64-bit addition
    addu $t3, $t3, $t2 # 32-bit low
    sltu $t6, $t3, $t7 # carry (compare new value with old value to check carry)

    addu $t4, $t4, $t5 # 32-bit high
    addu $t4, $t4, $t6

    # Next element
    addiu $t0, $t0, 4
    addiu $t1, $t1, 1
    j total_sum_loop

total_sum_done:
    sra $t5, $s1, 31 # Sign extension of Target

    # Compare 64-bit sum with Target
    bne $t4, $t5, no_precheck_match # continue to DFS if high 32-bit of sum dosn't equal high 32-bit of extended target
    bne $t3, $s1, no_precheck_match # # continue to DFS if low 32-bit of sum dosn't equal low 32-bit of target

    # Total sum equals Target
    la $t0, chosen
    li $t1, 0

# set all chosen 
select_all_loop: 
    bge $t1, $s3, total_sum_found

    li $t2, 1
    sw $t2, 0($t0)

    addiu $t0, $t0, 4
    addiu $t1, $t1, 1
    j select_all_loop

total_sum_found:
    li $v0, 1             # Solution found
    jr $ra

no_precheck_match:
    li $v0, 0             # Continue to DFS
    jr $ra

no_solution:
    li $v0, -1
    jr $ra