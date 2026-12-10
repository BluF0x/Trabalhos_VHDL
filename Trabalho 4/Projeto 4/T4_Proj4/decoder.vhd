----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date:    19:20:07 12/09/2026 
-- Design Name: 
-- Module Name:    decoder - Behavioral 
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


entity decoder is
    port( d_address_CPU: in std_logic_vector(31 downto 0);
    ce_CPU : in std_logic;
    rw_CPU : in std_logic;
    bw_CPU : in std_logic;
    rd_cmd, rd_next, wr_leds, wr_disp : out std_logic
    );
end decoder;

architecture Behavioral of decoder is

begin

    -- MMIO do Projeto 2: leitura de comandos e escrita de saidas.
    rd_cmd  <= '1' when ce_CPU='1' and rw_CPU='1' and bw_CPU='0' and d_address_CPU=x"FFFF0000" else '0';
    rd_next <= '1' when ce_CPU='1' and rw_CPU='1' and bw_CPU='0' and d_address_CPU=x"FFFF0004" else '0';
    wr_leds <= '1' when ce_CPU='1' and rw_CPU='0' and bw_CPU='0' and d_address_CPU=x"FFFF0008" else '0';
    wr_disp <= '1' when ce_CPU='1' and rw_CPU='0' and bw_CPU='0' and d_address_CPU=x"FFFF000C" else '0';

end Behavioral;