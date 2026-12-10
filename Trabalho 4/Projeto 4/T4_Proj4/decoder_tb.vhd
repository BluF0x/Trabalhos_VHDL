library ieee;
use ieee.std_logic_1164.all;

entity decoder_tb is end decoder_tb;
architecture Behavioral of decoder_tb is
    signal a : std_logic_vector(31 downto 0) := (others=>'0');
    signal ce, rw, bw : std_logic := '0';
    signal rd_cmd, rd_next, wr_leds, wr_disp : std_logic;
    signal test_done : std_logic := '0';
begin
    dut: entity work.decoder port map(a, ce, rw, bw, rd_cmd, rd_next, wr_leds, wr_disp);
    process
        procedure check(addr : std_logic_vector(31 downto 0);
                        e,r,b : std_logic; expected : std_logic_vector(3 downto 0)) is
        begin
            a<=addr; ce<=e; rw<=r; bw<=b; wait for 10 ns;
            assert (rd_cmd & rd_next & wr_leds & wr_disp)=expected
                report "Decodificacao MMIO incorreta" severity failure;
        end;
    begin
        check(x"FFFF0000",'1','1','0',"1000");
        check(x"FFFF0004",'1','1','0',"0100");
        check(x"FFFF0008",'1','0','0',"0010");
        check(x"FFFF000C",'1','0','0',"0001");
        check(x"FFFF0000",'0','1','0',"0000");
        check(x"FFFF0004",'1','0','0',"0000");
        check(x"FFFF0008",'1','1','0',"0000");
        check(x"FFFF000C",'1','0','1',"0000");
        check(x"10010000",'1','1','0',"0000");
        check(x"FFFF0010",'1','0','0',"0000");
        test_done<='1'; report "PASS: decoder_tb" severity note; wait;
    end process;
end Behavioral;
