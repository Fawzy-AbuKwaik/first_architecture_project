.data 
	msg: .asciiz "MARS is working"
	
.text 
.global main

main:
	li $v0, 4
	la $a0, msg
	syscall
	
	li $v0, 10
	syscall
			


 