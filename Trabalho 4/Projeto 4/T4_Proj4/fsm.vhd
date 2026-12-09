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
        ctrl_dspl : in std_logic; --1: conteudo do registrador; 0: "110001"
        suspend_ack : in std_logic;
        cmd_prox : out std_logic;
        dspl_en : out std_logic;
        cmd_ovr, prox_ovr : out std_logic;
        addr_reste : out std_logic;
        ctr_dspl : out std_logic;
        led_en : out std_logic;
        mostra_cmd : out std_logic;
        cmd_prox : out std_logic;
        suspend : out std_logic;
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
    RESUME_CPU,  
    --Mostra Texto
    START_READ,
    WAIT_TEXT_CPU,
    WAIT_FOR_USER,
    );

    pst, nst : STATE;
begin

    ctrl: process (clock, reset)
    begin 
        if reset='1' then
            pst <= INIT;
        elsif clock'event and clock='1' then
            pst <= nst;
        end if;
    end process;

    comb: process (pst, nst)
    begin 
        case pst is 
            pst => 
        end case;
    end process;
    

end Behavioral;

