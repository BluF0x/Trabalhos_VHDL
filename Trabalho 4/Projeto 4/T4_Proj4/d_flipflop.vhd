----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date:    19:51:00 12/08/2026 
-- Design Name: 
-- Module Name:    d_flipflop - Behavioral 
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

entity d_flipflop is
	port (
		clock, reset : in std_logic;
        enable : in std_logic;
		d : in std_logic;
		q : out std_logic
	);
end d_flipflop;

architecture Behavioral of d_flipflop is

begin
	process (clock, reset)
	begin
		if reset = '1' then
			q <= '0';
		elsif clock'event and clock='1' then
            if enable = '1' then
			    q <= d;
            end if;
		end if;
	end process;

end Behavioral;

