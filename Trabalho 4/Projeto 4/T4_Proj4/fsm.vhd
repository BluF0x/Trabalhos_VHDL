----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date:    19:34:26 12/08/2026 
-- Design Name: 
-- Module Name:    fsm - Behavioral 
-- Project Name: 
-- Target Devices: 
-- Tool versions: 
-- Description: 
--
-- Dependencies: 
--
-- Revision: 
-- Revision 0.01 - File Created
-- Additional Comments: 
--
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx primitives in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity fsm is
    port ( clock, reset : in std_logic;
        entra, proximo : in std_logic;
        chaves : in std_logic_vector(7 downto 0);

        --Display e LED
        ctrl_dspl : out std_logic; -- 1: conteudo do registrador; 0: "110001"
        led_en : out std_logic;
        dspl_en : out std_logic;
        
        --Input
        cmd_mux, prox_mux : out std_logic;
        addr_reset : out std_logic;
        mostra_cmd : out std_logic; -- 1: botões | 0: chaves
        cmd_prox : out std_logic;
		  cmd_pending, prox_pending : in std_logic;
        cmd_switches_in : in std_logic_vector(7 downto 0);
        cmd_read, prox_read : out std_logic;

        --End. do texto e CPU
        txt_end_reset : out std_logic; 
        txt_end_en : out std_logic;
        
        --CPU
        suspend_ack : in std_logic;
        suspend : out std_logic;
        ce_per, rw_per, bw_per : out std_logic;
        data_out, mmio_addr : out std_logic_vector(31 downto 0);
        d_addr_mux, d_out_mux : out std_logic;

        d_address_CPU : in std_logic_vector(31  downto 0);
        ce_CPU, rw_CPU, bw_CPU : in std_logic
    );
end fsm;

architecture Behavioral of fsm is
    type STATE is 
    (
    INIT, 
    CMD_IN, 
    --Armazena Texto
    SUSPEND_CPU, 
    WAIT_TEXT_INPUT,
    STORE_TEXT,
    GO_NEXT_ADDR,
    RESUME_CPU,  
    --Mostra Texto
    --Mostra Texto
    START_READ,
    WAIT_LED_CPU,
    WRITE_LED,
    WAIT_TEXT_CPU,
	  DISPLAY_CHARS,
    WAIT_FOR_PROX,
    WAIT_END_USER
    );

    constant CMD_MOSTRA_TXT : std_logic_vector(31 downto 0) := x"FFFF0000";
    constant PROX_PAR_CHAR : std_logic_vector(31 downto 0) := x"FFFF0004";
    constant LED_CHAR : std_logic_vector(31 downto 0) := x"FFFF0008";
    constant MOSTRADOR : std_logic_vector(31 downto 0) := x"FFFF000C";

    signal write_led_req, write_char, read_nex_char_req, espera_cmd : std_logic;
    signal pst, nst : STATE;
begin

        write_led_req <= '1' when
        suspend_ack = '0' and
        d_address_CPU = LED_CHAR and
        ce_CPU = '1' and
        rw_CPU = '0' and
        bw_CPU = '0' else '0';

    write_char <= '1' when
        suspend_ack = '0' and
        d_address_CPU = MOSTRADOR and
        ce_CPU = '1' and
        rw_CPU = '0' and
        bw_CPU = '0' else '0';

    read_nex_char_req <= '1' when
        suspend_ack = '0' and
        d_address_CPU = PROX_PAR_CHAR and
        ce_CPU = '1' and
        rw_CPU = '1' and
        bw_CPU = '0' else '0';

    espera_cmd <= '1' when
        suspend_ack = '0' and
        d_address_CPU = CMD_MOSTRA_TXT and
        ce_CPU = '1' and
        rw_CPU = '1' and
        bw_CPU = '0' else '0';
		  
	    -- Controle de leitura dos pedidos MMIO
    cmd_read <= espera_cmd;
    prox_read <= read_nex_char_req;
    ctrl: process (clock, reset)
    begin 
        if reset='1' then
            pst <= INIT;
        elsif clock'event and clock='1' then
            pst <= nst;
        end if;
    end process;

    comb: process (pst, entra, proximo, chaves, suspend_ack,
                   write_led_req, write_char, read_nex_char_req,
                   espera_cmd, cmd_pending, prox_pending,
                   cmd_switches_in)
    begin 
        nst <= pst;
        dspl_en <= '0';
		cmd_mux <= '0';
        prox_mux <= '0';
        addr_reset <= '0';
        ctrl_dspl <= '0';
        led_en <= '0';
        mostra_cmd <= '0';
        cmd_prox <= '0';
        suspend <= '0';
        txt_end_reset <= '0';
        txt_end_en <= '0';
        ce_per <= '0';
        bw_per <= '0';
        rw_per <= '0';
        d_out_mux <= '0';
        d_addr_mux <= '0';
		  
		  data_out <= (others => '0');
        mmio_addr <= (others => '0');
		  
        -- Seleciona a FSM para responder aos acessos MMIO.
        if espera_cmd = '1' then
            d_out_mux <= '1';
            d_addr_mux <= '1';
            mmio_addr <= CMD_MOSTRA_TXT;

            if cmd_pending = '1' then
                data_out <= x"000000" & cmd_switches_in;
            end if;

        elsif read_nex_char_req = '1' then
            d_out_mux <= '1';
            d_addr_mux <= '1';
            mmio_addr <= PROX_PAR_CHAR;
            data_out <= (0 => prox_pending, others => '0');
        end if;

        case pst is 
            when INIT =>
                addr_reset <= '1';
                nst <= CMD_IN;

            when CMD_IN =>
                mmio_addr <= CMD_MOSTRA_TXT;
                d_addr_mux <= '1';
                cmd_mux <= '1'; 
                cmd_prox <= '0';
                mostra_cmd <= '1';
                if entra = '1' then
                    --Quando 'entra' é pressionado, Atualiza addr_cmd_mostratexto com a seleção  
                    ce_per <= '1';
                    bw_per <= '1';
                    rw_per <= '0';

                    if chaves(0) = '0' then
                        nst <= SUSPEND_CPU;
                    else 
                        nst <= START_READ;
                    end if;
                end if;

            -- Ciclo de leitura
            when SUSPEND_CPU =>
                --Limpa conteudo de Addr_Cmd_MostraTexto
                ce_per <= '1';
                bw_per <= '1';
                rw_per <= '0';
                d_out_mux <= '1';
				    data_out <= (others => '0');
                d_addr_mux <= '1';
                mmio_addr <= CMD_MOSTRA_TXT;

                --Vai para o o endereço de armazenamento inicial
                txt_end_reset <= '1'; 
                suspend <= '1';
                if suspend_ack = '1' then
                    nst <= WAIT_TEXT_INPUT;
                end if;

--            when WAIT_TEXT_INPUT =>
--                prox_mux <= '1';
--                suspend <= '1';
--                mostra_cmd <= '0';
--                if proximo = '1' then
--                    nst <= STORE_TEXT;
--                end if;

					 when WAIT_TEXT_INPUT =>
                prox_mux <= '1';
                suspend <= '1';
                mostra_cmd <= '0';
                if entra = '1' then
                    nst <= STORE_TEXT;
                end if;

                        when STORE_TEXT =>
                ce_per <= '1';
                bw_per <= '1';
                rw_per <= '0';
                suspend <= '1';
                mostra_cmd <= '1';

                if chaves = "00000000" then
                    nst <= RESUME_CPU;
                else
                    nst <= GO_NEXT_ADDR;
                end if;

            when GO_NEXT_ADDR =>
                suspend <= '1';
                txt_end_en <= '1';
                nst <= WAIT_TEXT_INPUT;
                
            
            when RESUME_CPU =>
                suspend <= '0';
                if suspend_ack = '0' then
                    nst <= CMD_IN;
                end if;

--            --Ciclo de escrita
--            when START_READ =>
--                --Limpa conteudo de Addr_Cmd_MostraTexto
--                ce_per <= '1';
--                bw_per <= '1';
--                rw_per <= '0';
--                d_out_mux <= '1';
--                d_addr_mux <= '1';
--                data_out <= (others => '0');
--                mmio_addr <= CMD_MOSTRA_TXT;
--                
--                ctrl_dspl <= '1';
--                nst <= WAIT_LED_CPU;


				    when START_READ =>
                -- Pedido permanece ativo ate a leitura pela CPU.
                ctrl_dspl <= '1';
                nst <= WAIT_LED_CPU;

                        when WAIT_LED_CPU =>
                ctrl_dspl <= '1';
                if write_led_req = '1' then
                    led_en <= '1';
                    nst <= WRITE_LED;
                end if;

            when WRITE_LED =>
                ctrl_dspl <= '1';
                if write_led_req = '0' then
                    nst <= WAIT_TEXT_CPU;
                end if;

            when WAIT_TEXT_CPU =>
                ctrl_dspl <= '1';
                if write_char = '1' then
                    dspl_en <= '1';
                    nst <= DISPLAY_CHARS;
                end if;

                        when DISPLAY_CHARS =>
                ctrl_dspl <= '1';

                -- Identifica se a CPU terminou o texto
                -- ou aguarda o pedido do proximo par.
                if espera_cmd = '1' then
                    nst <= WAIT_END_USER;
                elsif read_nex_char_req = '1' then
                    nst <= WAIT_FOR_PROX;
                end if;

            when WAIT_FOR_PROX =>
                ctrl_dspl <= '1';
                cmd_prox <= '1';
                prox_mux <= '1';

                if proximo = '1' then
                    nst <= WAIT_LED_CPU;
                end if;

            when WAIT_END_USER =>
                ctrl_dspl <= '1';

                if proximo = '1' then
                    nst <= CMD_IN;
                end if;

            when others =>
                nst <= INIT;
        end case;
    end process;

end Behavioral;