# This program was run by an coding agent (Codex) to make it readable for cooperation purposes.
# ============================================================================
# UFSC - Linguagem de Descricao de Hardware
# T4 - Projeto 2: Software de exibicao de texto ASCIIE
# Arquitetura: MIPS_S | Ambiente de validacao: MARS 4.5
# ============================================================================
# OBJETIVO
# Ler um texto terminado em NULL (0x00) na memoria de dados e enviar seus
# caracteres, dois por vez, ao periferico por meio de MMIO.
#
# O periferico (Projetos 3 e 4) insere o texto na RAM, controla os botoes,
# os LEDs e o mostrador. O software apenas executa o comando Mostrar Texto.
#
# MAPA DE MEMORIA E INTERFACE (enderecos de 32 bits)
# 0x10010000 - 0x100100FF : buffer de texto (256 bytes)
# 0xFFFF0000 : Mostra Texto  | leitura CPU | bit 0: 0 = espera, 1 = pedido
# 0xFFFF0004 : Proximo Par   | leitura CPU | 0 = espera, 1 = pedido
# 0xFFFF0008 : LEDs          | escrita CPU | bits [1:0] de validade
# 0xFFFF000C : Mostrador     | escrita CPU | bits [15:0] de caracteres
#
# CONVENCOES DE INTEGRACAO
# - O pedido Mostrar Texto considera somente SW0 (bit 0).
#   Os demais bits das chaves sao ignorados pelo software.
# - O buffer aceita ate 255 caracteres mais NULL. O periferico deve garantir
#   a terminacao e nao ultrapassar o buffer; o software nao verifica limites.
# - O texto e armazenado em bytes consecutivos, em memoria little-endian.
# - A CPU usa LW para ler os pedidos e SW para escrever as duas saidas.
# - O periferico deve manter os pedidos ativos ate serem atendidos. Proposta
#   de protocolo: limpar o pedido correspondente ao receber a escrita no
#   Mostrador, antes de a CPU voltar a consultar esse pedido.
#   No MARS, essa operacao e realizada manualmente.
# - A CPU escreve os LEDs primeiro e o Mostrador depois. O periferico pode
#   usar a escrita no Mostrador como evento de atualizacao do par completo.
# - O primeiro caractere ocupa os bits [15:8]; o segundo, os bits [7:0].
# - Flags de validade (conforme o algoritmo do enunciado):
#     0b00 = nenhum caractere; 0b01 = um caractere; 0b11 = dois caracteres.
#   ATENCAO: com 0b01, o caractere valido esta no byte superior. O hardware
#   deve interpretar 01 de acordo com essa convencao, nao como uma mascara
#   direta dos bytes. Confirmar a associacao fisica LD1/LD0 com o professor.
# - NULL no primeiro byte: envia 0x0000 e flags 00. NULL no segundo byte:
#   envia o primeiro caractere no byte superior e flags 01.
# - A CPU retorna ao laco de comandos apos enviar o NULL. Cabe ao periferico
#   controlar o ponto decimal de fim de texto e o retorno a 8.8.8.8. apos
#   Proximo. Para texto de tamanho par, o par 0000 indica fim; o periferico
#   pode preservar o ultimo par valido para indicar o fim no ultimo digito.
#   Nao enviar outro pedido de par apos detectar NULL.
# - Os detalhes de reconhecimento dos pedidos, posicao do caractere unico
#   e indicacao visual devem ser acordados na integracao. Nao foram testados
#   em hardware nesta etapa.
# - MARS: configuracao Default, delayed branching desativado, pseudo-
#   instrucoes habilitadas. Nao conectar o Keyboard and Display Simulator
#   durante a emulacao manual, pois utiliza os mesmos enderecos MMIO.
#
# REGISTRADORES
# $s0 : endereco inicial do buffer
# $s1 : endereco MMIO do comando Mostrar Texto
# $s2 : endereco MMIO do pedido Proximo Par
# $s3 : endereco MMIO dos LEDs de validade
# $s4 : endereco MMIO do mostrador
# $s5 : ponteiro para o par atual no buffer
# $t0 : valor lido de um pedido MMIO
# $t1 : primeiro caractere (byte sem sinal)
# $t2 : segundo caractere (byte sem sinal)
# $t3 : par de caracteres combinado em 16 bits
# $t4 : codigo de validade dos caracteres (0, 1 ou 3)
# ============================================================================

.data

# Reserva 256 bytes para o texto inserido pelo periferico.
Texto_inserido:       .space 256

# Constantes em RAM que armazenam os enderecos MMIO do periferico.
# Estas variaveis contem enderecos; nao sao os registradores MMIO em si.
Addr_Cmd_MostraTexto: .word 0xFFFF0000
Addr_ProxParCaracs:   .word 0xFFFF0004
Addr_LedCharas:       .word 0xFFFF0008
Add_Mostrador:        .word 0xFFFF000C

.text
.globl main

# 1. Inicializacao dos enderecos e do ponteiro de leitura.
main:
    la   $s0, Texto_inserido
    lw   $s1, Addr_Cmd_MostraTexto
    lw   $s2, Addr_ProxParCaracs
    lw   $s3, Addr_LedCharas
    lw   $s4, Add_Mostrador

    addu $s5, $s0, $zero

# 2. Aguarda o pedido Mostrar Texto do periferico (polling).
Espera_comando:
    lw   $t0, 0($s1)                         # Le o pedido em MMIO.
    andi $t0, $t0, 0x0001			#verifica somente o SW0
    beq  $t0, $zero, Espera_comando           # Se zero, continua esperando.

# 3. Novo comando: reinicia a leitura desde o inicio do texto.
Comando_recebido:
    addu $s5, $s0, $zero

# 4. Le ate dois caracteres consecutivos do buffer.
Leitura_caracters:
    lbu  $t1, 0($s5)                         # Le o primeiro byte sem sinal.
    addu $t2, $zero, $zero                   # Inicializa o segundo com NULL.
    beq  $t1, $zero, Combina_characteres      # Se fim, nao le o segundo byte.
    lbu  $t2, 1($s5)                         # Le o segundo byte sem sinal.

# 5. Combina dois bytes em uma palavra de 16 bits.
# Exemplo: 'A' (0x41) e 'B' (0x42) -> 0x00004142.
Combina_characteres:
    sll  $t3, $t1, 8                         # Primeiro caractere em [15:8].
    or   $t3, $t3, $t2                       # Segundo caractere em [7:0].

# 6. Determina quantos caracteres do par sao validos.
verificar_char:
    addu $t4, $zero, $zero                   # Inicialmente: 00 (nenhum).
    beq  $t1, $zero, Envia_char               # Primeiro NULL: mantem 00.
    addiu $t4, $zero, 1                      # Pelo menos um: 01.
    beq  $t2, $zero, Envia_char               # Segundo NULL: mantem 01.
    addiu $t4, $zero, 3                      # Dois validos: 11.

# 7. Envia a validade e os caracteres ao periferico, nessa ordem.
Envia_char:
    sw   $t4, 0($s3)                         # Escreve flags em 0xFFFF0008.
    sw   $t3, 0($s4)                         # Escreve par em 0xFFFF000C.

# 8. Verifica o fim do texto depois de transmitir a saida.
# Se qualquer caractere for NULL, o comando Mostrar Texto terminou.
verificar:
    beq  $t1, $zero, Espera_comando
    beq  $t2, $zero, Espera_comando

# 9. Aguarda o pedido Proximo Par. Nao altera o ponteiro enquanto espera.
Espprox:
    lw   $t0, 0($s2)                         # Le o pedido em 0xFFFF0004.
    beq  $t0, $zero, Espprox                  # Se zero, permanece no laco.
    addiu $s5, $s5, 2                        # Avanca dois bytes no buffer.
    j    Leitura_caracters                   # Processa o proximo par.

# ============================================================================
# REFERENCIA PARA VALIDACAO (MARS / TESTBENCH DO PROJETO 3)
# Texto  | Palavras em RAM (little-endian) | Mostrador / Flags, em sequencia
# HELLO  | 4C4C4548, 0000004F             | 4845/11, 4C4C/11, 4F00/01
# ABCD   | 44434241, 00000000             | 4142/11, 4344/11, 0000/00
# Vazio  | 44434200                       | 0000/00 (ignora B, C e D)
# E9     | 000000E9                       | E900/01
#
# Para cada teste, iniciar com os pedidos MMIO zerados, preencher o buffer,
# solicitar Mostrar Texto e aguardar cada escrita no Mostrador. Limpar o
# pedido atendido e solicitar o par seguinte apenas quando necessario.
# Sem novo pedido, o par e o ponteiro devem permanecer inalterados.
# Apos o NULL, a CPU retorna ao polling de Mostrar Texto.
# ============================================================================
