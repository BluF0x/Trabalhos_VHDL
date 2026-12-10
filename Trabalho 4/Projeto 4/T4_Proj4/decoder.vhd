library ieee;
use ieee.std_logic_1164.all;

-- MMIO do Projeto 2: leitura de comandos e escrita de saidas.
entity decoder is
    port (d_address_CPU : in std_logic_vector(31 downto 0);
          ce_CPU, rw_CPU, bw_CPU : in std_logic;
          rd_cmd, rd_next, wr_leds, wr_disp : out std_logic);
end decoder;
architecture Behavioral of decoder is
begin
    rd_cmd  <= '1' when ce_CPU='1' and rw_CPU='1' and bw_CPU='0' and d_address_CPU=x"FFFF0000" else '0';
    rd_next <= '1' when ce_CPU='1' and rw_CPU='1' and bw_CPU='0' and d_address_CPU=x"FFFF0004" else '0';
    wr_leds <= '1' when ce_CPU='1' and rw_CPU='0' and bw_CPU='0' and d_address_CPU=x"FFFF0008" else '0';
    wr_disp <= '1' when ce_CPU='1' and rw_CPU='0' and bw_CPU='0' and d_address_CPU=x"FFFF000C" else '0';
end Behavioral;
