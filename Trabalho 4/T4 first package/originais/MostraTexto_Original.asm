# T4 project 2
#software de texto ASCIIE
.data

#text buffer

Texto_inserido: 	.space 256

#address MMIO do perifefyico

Addr_Cmd_MostraTexto: 	.word 0xFFFF0000
Addr_ProxParCaracs:	.word 0xFFFF0004
Addr_LedCharas: 	.word 0xFFFF0008
Add_Mostrador: 		.word 0xFFFF000C

.text
.globl main

main:

	#bufffer start addresss
	la $s0, Texto_inserido
	
	#MMIO address loadding
	lw $s1, Addr_Cmd_MostraTexto
	lw $s2, Addr_ProxParCaracs
	lw $s3, Addr_LedCharas
	lw $s4, Add_Mostrador
	
	#text pointer
	addu $s5, $s0, $zero
	
	#periphery command wait loop
	Espera_comando:		
	
		lw $t0, 0($s1)
		
		beq $t0, $zero, Espera_comando
		
	#loop brteaker
	Comando_recebido:

		#reset pointer
		addu $s5, $s0, $zero
	
	
	Leitura_caracters:
	#read first chartatctrer
	lbu $t1, 0($s5)
	
	#ini first char
	addu $t2, $zero, $zero
	
	#nothing after null
	beq $t1, $zero, Combina_characteres
	
	#read second
	lbu $t2, 1($s5)
	
	#read 2dn chra
	Combina_characteres:
		#8bit shift
		sll $t3, $t1, 8
		
		#time to or trhem
		or $t3,  $t3, $t2


	verificar_char:
	
		#zero valids
		addu $t4, $zero, $zero
		
		#if char1 is null
		beq $t1, $zero, Envia_char
		
		#min 1 valid
		addiu $t4, $zero, 1
		
		#if second null
		beq $t2, $zero, Envia_char
		
		#both valid
		addiu $t4, $zero, 3
		
	Envia_char:
		
		#valid flag to LED
		sw $t4, 0($s3)
		
		#characters to display
		sw $t3, 0($s4)
		
	verificar:
		#EOT first null
		beq $t1, $zero, Espera_comando
		
		#EOT second null
		beq $t2, $zero, Espera_comando
		
	Espprox:
	#read nextpair
		lw $t0, 0($s2)
		
		#wait
		beq $t0, $zero, Espprox
		
		#two byews advace
		addiu $s5, $s5, 2
		
		#next
		j Leitura_caracters