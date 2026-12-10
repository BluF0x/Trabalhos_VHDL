----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date:    19:20:31 12/09/2026 
-- Design Name: 
-- Module Name:    perif_top - Behavioral 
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

entity perif_top is
    generic (
        DEBOUNCE_DIVISION_RATE : integer := 4_000_000
    );

    port(clock, reset : in std_logic;
        entra, proximo : in std_logic;
        chaves : in std_logic_vector(7 downto 0);
        an : out std_logic_vector(3 downto 0);
        dec_ddp : out std_logic_vector(7 downto 0);
        led0, led1 : out std_logic
    );
end perif_top;

architecture Behavioral of perif_top is
    signal d_out_mux, d_addr_mux : std_logic;
    signal mmio_addr : std_logic_vector(31 downto 0);

    signal entra_in, prox_in : std_logic;
    signal ctrl_dspl_int, led_en_int, dspl_en_int : std_logic;
    signal cmd_mux_int, prox_mux_int, addr_reset_int : std_logic;
    signal mostra_cmd_int, cmd_prox_int : std_logic;
    signal cmd_pending_int, prox_pending_int : std_logic;
    signal cmd_read_int, prox_read_int : std_logic;
    signal cmd_switches_int : std_logic_vector(7 downto 0);
	 
    signal txt_end_reset_int, txt_end_en_int : std_logic;
    signal suspend_fsm_int, ce_per_fsm_int, rw_per_fsm_int, bw_per_fsm_int : std_logic;
    signal data_out_int : std_logic_vector(31 downto 0);

    -- CPU signals
    signal sel_CPU_int, reset_CPU_int : std_logic;
    signal suspend_int, suspend_ack_int : std_logic;
    signal ce_Per_int, rw_Per_int, bw_Per_int : std_logic;
    signal ce_CPU_int, rw_CPU_int, bw_CPU_int : std_logic;
    signal d_address_per_int, d_address_per_p, d_address_Per_fsm : std_logic_vector(31 downto 0);
    signal data_out_per_int, data_out_per_p, data_out_per_fsm  : std_logic_vector(31 downto 0);
    signal d_address_CPU_int, data_out_CPU_int, data_out_RAM_int : std_logic_vector(31 downto 0);

begin

    sel_CPU_int <= '0';

    suspend_int <= suspend_fsm_int;
    ce_Per_int <= ce_per_fsm_int;
    rw_Per_int <= rw_per_fsm_int;
    bw_Per_int <= bw_per_fsm_int;

    data_out_per_fsm <= data_out_int;
    d_address_per_fsm <= mmio_addr;



    -- Mux que troca o input da CPU entre periferico e fsm 
    data_out_per_int <= data_out_per_fsm when d_out_mux = '1' else data_out_per_p;
    d_address_per_int <= d_address_per_fsm when d_addr_mux = '1' else d_address_per_p;
	 
        deb_entra: entity work.debounce
    generic map(DIVISION_RATE => DEBOUNCE_DIVISION_RATE)
    port map(
        clock=> clock,
        reset=> reset,
        key=> entra,
        debkey=> entra_in
    );

        deb_proximo: entity work.debounce
    generic map(DIVISION_RATE => DEBOUNCE_DIVISION_RATE)
    port map(
        clock=> clock,
        reset=> reset,
        key=> proximo,
        debkey=> prox_in
    );

    fsm: entity work.fsm port map(
        clock => clock,
        reset => reset,
        entra => entra_in,
        proximo => prox_in,
        chaves => chaves,
        ctrl_dspl => ctrl_dspl_int,
        led_en => led_en_int,
        dspl_en => dspl_en_int,
        cmd_mux => cmd_mux_int,
        prox_mux => prox_mux_int,
        addr_reset => addr_reset_int,
        mostra_cmd => mostra_cmd_int,
        cmd_prox => cmd_prox_int,
        cmd_pending => cmd_pending_int,
        prox_pending => prox_pending_int,
        cmd_switches_in => cmd_switches_int,
        cmd_read => cmd_read_int,
        prox_read => prox_read_int,
        txt_end_reset => txt_end_reset_int,
        txt_end_en => txt_end_en_int,
        suspend_ack => suspend_ack_int,
        suspend => suspend_fsm_int,
        ce_per => ce_per_fsm_int,
        rw_per => rw_per_fsm_int,
        bw_per => bw_per_fsm_int,
        data_out => data_out_int,
        mmio_addr => mmio_addr,
        d_addr_mux => d_addr_mux,
        d_out_mux => d_out_mux,
        d_address_CPU => d_address_CPU_int,
        ce_CPU => ce_CPU_int,
        rw_CPU => rw_CPU_int,
        bw_CPU => bw_CPU_int
    );

    periferico: entity work.periferico port map(
        clock => clock,
        reset => reset,
        entra => entra_in,
        proximo => prox_in,
        chaves => chaves,
        ce_CPU => ce_CPU_int,
        rw_CPU => rw_CPU_int,
        bw_CPU => bw_CPU_int,
        suspend_ack => suspend_ack_int,
        data_out_CPU => data_out_CPU_int,
        d_address_CPU => d_address_CPU_int,
        txt_end_reset => txt_end_reset_int,
        txt_end_en => txt_end_en_int,
        ctrl_dspl => ctrl_dspl_int,
        char_ff_en => led_en_int,
        dspl_reg_en => dspl_en_int,
        mostra_cmd => mostra_cmd_int,
        cmd_prox => cmd_prox_int,
        cmd_mux => cmd_mux_int,
        prox_mux => prox_mux_int,
        cmd_read => cmd_read_int,
        prox_read => prox_read_int,
        cmd_pending => cmd_pending_int,
        prox_pending => prox_pending_int,
        cmd_switches_out => cmd_switches_int,
        ce_perif => open,
        rw_perif => open,
        bw_perif => open,
        d_address_perif => d_address_per_p,
        data_out_perif => data_out_per_p,
        suspend => open,
        LED1 => led1,
        LED0 => led0,
        dec_ddp => dec_ddp,
        an => an
    );

    mips_s_withbrams: entity work.MIPS_S_withBRAMs port map(
        clock => clock,
        reset => reset,
        sel_CPU => sel_CPU_int,
        reset_CPU => reset_CPU_int,
        suspend => suspend_int,
        ce_Per => ce_Per_int,
        rw_Per => rw_Per_int,
        bw_Per => bw_Per_int,
        d_address_Per => d_address_per_int,
        data_out_Per => data_out_per_int,
        suspend_ack => suspend_ack_int,
        ce_CPU => ce_CPU_int,
        rw_CPU => rw_CPU_int,
        bw_CPU => bw_CPU_int,
        d_address_CPU => d_address_CPU_int,
        data_out_CPU => data_out_CPU_int,
        data_out_RAM => data_out_RAM_int
    );

end Behavioral;

