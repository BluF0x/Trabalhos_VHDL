library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- T4: teste do debounce original de Ney, com divisor reduzido.
-- Valida toque curto, intervalo de recuperacao e autorrepeticao.
entity debounce_tb is
end debounce_tb;
architecture Behavioral of debounce_tb is
    signal clock, reset, key : std_logic := '0';
    signal debkey : std_logic;
    signal pulse_count : natural := 0;
    signal test_done : std_logic := '0';
begin
    clock <= not clock after 10 ns when test_done='0' else '0';
    dut: entity work.debounce generic map(DIVISION_RATE=>8)
        port map(clock=>clock, reset=>reset, key=>key, debkey=>debkey);
    monitor: process(clock)
        variable prev : std_logic := '0';
    begin
        if rising_edge(clock) then
            if reset='1' then
                pulse_count<=0; prev:='0';
            else
                assert not (prev='1' and debkey='1')
                    report "FAIL debounce: pulso maior que um ciclo" severity failure;
                if debkey='1' then pulse_count<=pulse_count+1; end if;
                prev:=debkey;
            end if;
        end if;
    end process;
    stimulus: process
    begin
        reset<='1'; wait for 101 ns; reset<='0'; wait for 100 ns;
        key<='1'; wait for 40 ns; key<='0'; wait for 2 us;
        assert pulse_count=1 report "FAIL debounce: toque curto" severity failure;
        key<='1'; wait for 40 ns; key<='0'; wait for 2 us;
        assert pulse_count=2 report "FAIL debounce: segundo toque" severity failure;
        key<='1'; wait for 6 us; key<='0'; wait for 2 us;
        assert pulse_count>3 report "FAIL debounce: autorrepeticao ausente" severity failure;
        test_done<='1'; report "PASS: debounce isolado (inclui autorrepeticao)" severity note;
        wait;
    end process;
end Behavioral;
