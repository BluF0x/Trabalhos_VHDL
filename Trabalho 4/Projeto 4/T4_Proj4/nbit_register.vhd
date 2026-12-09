----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date:    20:59:58 12/08/2026 
-- Design Name: 
-- Module Name:    nbit_register - Behavioral 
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

entity nbit_register is
	generic (
		N : positive := 32
	);
	port (
		clock, reset : in std_logic;
		enable : in std_logic;
		d : in std_logic_vector(N - 1 downto 0);
		q : out std_logic_vector(N - 1 downto 0)
	);
end nbit_register;

architecture Behavioral of nbit_register is

begin
	process (clock, reset)
	begin
		if reset = '1' then
			q <= (others => '0');
		elsif clock'event and clock='1' then
			if enable = '1' then
				q <= d;
			end if;
		end if;
	end process;

end Behavioral;

