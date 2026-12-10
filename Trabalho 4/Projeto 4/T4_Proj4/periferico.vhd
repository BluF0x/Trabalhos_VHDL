----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date:    19:34:19 12/08/2026 
-- Design Name: 
-- Module Name:    periferico - Behavioral 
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
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx primitives in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity periferico is
    port ( clock, reset : in std_logic;
    entra, proximo : in std_logic;
    chaves : in std_logic_vector(7 downto 0);
    ce_CPU, rw_CPU, bw_CPU : in std_logic;
    suspend_ack : in std_logic;
    data_out_CPU, d_address_CPU : in std_logic_vector(31 downto 0);
    
	txt_end_reset : in std_logic;
    txt_end_en : in std_logic;
	 
	     ctrl_dspl, char_ff_en, dspl_reg_en : in std_logic;
    mostra_cmd, cmd_prox, cmd_mux, prox_mux : in std_logic;
    
	ce_perif, rw_perif, bw_perif : out std_logic;
    d_address_perif, data_out_perif : out std_logic_vector(31 downto 0);
    suspend : out std_logic;
    LED1, LED0 : out std_logic;
    dec_ddp : out std_logic_vector(7 downto 0);
    an : out std_logic_vector(3 downto 0)
    );
end periferico;

architecture Behavioral of periferico is
    constant START_ADDR : unsigned(31 downto 0) := x"10010000";

        -- Flip Flops
    signal prox_ff_d, prox_ff_q, prox_ff_en : std_logic;
    signal cmd_ff_d, cmd_ff_q, cmd_ff_en : std_logic;
    signal char1_ff_d, char1_ff_q : std_logic;
    signal char2_ff_d, char2_ff_q : std_logic;

    --Sinais da maquina de estado
        signal prox_s : std_logic;

    --Registradores

    signal current_address : unsigned(31 downto 0);
    --signal dspl_reg_en : std_logic;
    signal dspl_reg_q, dspl_reg_d : std_logic_vector(15 downto 0);

        signal mux_cmd_prox : std_logic;
    signal mux_cmd_mostra, cmd_prox_out, chaves_filtro : std_logic_vector(31 downto 0);

    signal d3, d2, d1, d0 : std_logic_vector(5 downto 0);
	 
	     signal cmd_set, prox_set : std_logic;
    signal cmd_read, prox_read : std_logic;
    signal cmd_switches : std_logic_vector(7 downto 0);
	     signal has_pair : std_logic;
    signal dspl_capture_en : std_logic;
	 
	 
begin


	    -- Preserva o ultimo par valido quando a CPU envia NULL.
    dspl_capture_en <= dspl_reg_en when
        char1_ff_q='1' or has_pair='0' else '0';

    display_history: process(clock, reset)
    begin
        if reset='1' then
            has_pair <= '0';
        elsif rising_edge(clock) then
            if ctrl_dspl='0' then
                has_pair <= '0';
            elsif dspl_reg_en='1' and char1_ff_q='1' then
                has_pair <= '1';
            end if;
        end if;
    end process;


    -- Controle dos registradores de pedido MMIO
    cmd_set <= cmd_mux and entra;
    prox_set <= prox_mux and cmd_prox and proximo;

    cmd_read <= '1' when
        ce_CPU='1' and rw_CPU='1' and bw_CPU='0' and
        d_address_CPU=x"FFFF0000" else '0';

    prox_read <= '1' when
        ce_CPU='1' and rw_CPU='1' and bw_CPU='0' and
        d_address_CPU=x"FFFF0004" else '0';

    cmd_ff_en <= cmd_set or cmd_read;
    cmd_ff_d <= cmd_set;

    prox_ff_en <= prox_set or prox_read;
    prox_ff_d <= prox_set;

    -- Armazena todas as chaves no momento do comando
    cmd_reg: entity work.nbit_register
    generic map(N => 8)
    port map(
        clock => clock,
        reset => reset,
        enable => cmd_set,
        d => chaves,
        q => cmd_switches
    );


    cmd_ff: entity work.d_flipflop port map(
        clock => clock,
        reset => reset, 
        enable => cmd_ff_en,
        d => cmd_ff_d,
        q => cmd_ff_q
    );

    prox_ff: entity work.d_flipflop port map(
        clock => clock,
        reset => reset, 
        enable => prox_ff_en,
        d => prox_ff_d,
        q => prox_ff_q
    );

    char1_ff: entity work.d_flipflop port map(
        clock =>clock,
        reset =>reset,
        enable => char_ff_en,
        d => char1_ff_d,
        q => char1_ff_q
    );

    char2_ff: entity work.d_flipflop port map(
        clock =>clock,
        reset =>reset,
        enable => char_ff_en,
        d => char2_ff_d,
        q => char2_ff_q
    );

--    txt_end_reg: entity work.nbit_register 
--    generic map (N => 32)
--    port map(
--        clock => clock,
--        reset => '0',  -- Reset carrega o valor padrão 0x10010000
--        enable => txt_end_en,
--        d => txt_end_d,
--        q => txt_end_q
--    );

    dspl_reg: entity work.nbit_register
    generic map (N=> 16)
    port map(
        clock => clock,
        reset => reset,
		  enable => dspl_capture_en,
        d => dspl_reg_d,
        q => dspl_reg_q
    ); 

    dspl_driver: entity work.dspl_drv
    port map(
        clock => clock,
        reset => reset, 
        d3 => d3,
        d2 => d2,
        d1 => d1,
        d0 => d0,
        dec_ddp => dec_ddp,
        an => an
    );
        
    chaves_filtro <= x"000000" & chaves;

        --Mux
    mux_cmd_prox <= prox_ff_q when
        d_address_CPU=x"FFFF0004" else cmd_ff_q;

    cmd_prox_out <= (0 => mux_cmd_prox, others => '0');

    mux_cmd_mostra <= chaves_filtro when
        suspend_ack='1' and mostra_cmd='1' else
        x"000000" & cmd_switches when
        d_address_CPU=x"FFFF0000" and cmd_ff_q='1' else
        cmd_prox_out when
        d_address_CPU=x"FFFF0000" or
        d_address_CPU=x"FFFF0004" else
        (others=>'0');

    data_out_perif <= mux_cmd_mostra;



    --DISPLAY 
    dspl_reg_d <= data_out_CPU(15 downto 0);

    d3 <= '1' & dspl_reg_q(15 downto 12) & '1'
          when ctrl_dspl='1' else "110000";

    d2 <= '1' & dspl_reg_q(11 downto 8) &
          (not char1_ff_q or char2_ff_q)
          when ctrl_dspl='1' else "110000";

    d1 <= '1' & dspl_reg_q(7 downto 4) & '1'
          when ctrl_dspl='1' else "110000";

    d0 <= '1' & dspl_reg_q(3 downto 0) &
          (not (has_pair and not char1_ff_q and not char2_ff_q))
          when ctrl_dspl='1' else "110000";

    --LEDS
        --LEDS
    char1_ff_d <= data_out_CPU(0);
    char2_ff_d <= data_out_CPU(1);

    LED1 <= char1_ff_q when ctrl_dspl='1' else '0';
    LED0 <= char2_ff_q when ctrl_dspl='1' else '0';
    
       --End. periférico
    d_address_perif <= std_logic_vector(current_address);

    txt_end_inc: process(clock)
    begin
        if clock'event and clock='1' then
            if reset='1' or txt_end_reset='1' then 
                current_address <= START_ADDR;
            elsif txt_end_en='1' then
                current_address <= current_address + 1;
            end if;
        end if;
    end process;


end Behavioral;

