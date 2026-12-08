library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;  -- Need this for unsigned type

-- ============================================================================
-- Clock Divider Module
-- ============================================================================
-- Takes the fast 100 MHz FPGA clock and divides it down to two slower clocks:
--   1. slow_clk (~1 kHz)     - Used for button debouncing and FSM logic
--   2. Blinking_clk (~2 Hz)  - Used for LED blinking effect on success
-- ============================================================================

entity clock_divider is
    port(
        clk          : in  std_logic;  -- 100 MHz input from FPGA board
        slow_clk     : out std_logic;  -- ~1 kHz output (for debouncing)
        Blinking_clk : out std_logic   -- ~2 Hz output (for LED blink)
    );
end entity clock_divider;

architecture Behavioral of clock_divider is
    
    -- Counter for generating slow_clk (25 bits = counts up to 33 million+)
    signal div_counter      : unsigned(24 downto 0) := (others => '0');
    
    -- Counter for generating Blinking_clk (separate counter for independence)
    signal Blinking_counter : unsigned(24 downto 0) := (others => '0');
    
begin
    
    -- ========================================================================
    -- Counter Process - Runs on every 100 MHz clock edge
    -- ========================================================================
    -- Both counters increment continuously, creating a binary count
    -- Think of it like an odometer that never stops rolling
    -- ========================================================================
    process(clk)
    begin
        if rising_edge(clk) then  -- Trigger on rising edge (0 -> 1 transition)
            
            -- Increment both counters every 10 nanoseconds (100 MHz period)
            div_counter      <= div_counter + 1;
            Blinking_counter <= Blinking_counter + 1;
            
        end if;
    end process;
    
    -- ========================================================================
    -- Clock Output Assignment
    -- ========================================================================
    -- We tap into specific bits of the counters to get slower clock signals
    -- Higher bit number = slower toggle rate (divides by larger power of 2)
    -- ========================================================================
    
    -- Bit 16 toggles at ~1.5 kHz (100 MHz / 2^17 ≈ 763 Hz per edge)
    -- This gives us roughly 1 kHz which is perfect for button sampling
    slow_clk  <= div_counter(16);
    
    -- Bit 23 toggles at ~3 Hz (100 MHz / 2^24 ≈ 5.96 Hz per edge)
    -- This creates a visible ~2 Hz blink rate (on for 420ms, off for 420ms)
    Blinking_clk <= Blinking_counter(23);
    
end architecture Behavioral;