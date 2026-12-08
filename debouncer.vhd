library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ============================================================================
-- Button Debouncer Module
-- ============================================================================
-- Physical buttons are noisy! When you press them, they "bounce" electrically
-- before settling to a stable state. This can cause one press to register as
-- multiple presses. This module cleans up the button signals by requiring
-- 50ms of stable high signal before generating a single clean pulse.
-- ============================================================================

entity debouncer is
    port(
        slow_clk   : in  std_logic;  -- ~1 kHz sampling clock from clock_divider
        
        -- Raw button inputs from FPGA pins (noisy signals)
        btnl       : in  std_logic;  -- Left button
        btnr       : in  std_logic;  -- Right button
        btnu       : in  std_logic;  -- Up button
        btnd       : in  std_logic;  -- Down button
        btnc       : in  std_logic;  -- Center button
        
        -- Clean single-pulse outputs (one pulse per press, no bouncing)
        LEFT_OUT   : out std_logic;
        RIGHT_OUT  : out std_logic;
        UP_OUT     : out std_logic;
        DOWN_OUT   : out std_logic;
        CENTER_OUT : out std_logic
    );
end entity debouncer;

architecture Behavioral of debouncer is
    
    -- ========================================================================
    -- Debounce Configuration
    -- ========================================================================
    -- At 1 kHz sampling, 50 counts = 50ms of required stability
    -- This is long enough to filter out mechanical bouncing
    -- ========================================================================
    constant Maxdebounces : unsigned(15 downto 0) := to_unsigned(50, 16);
    
    -- ========================================================================
    -- Record Type for Debounce State
    -- ========================================================================
    -- Each button needs to track two things:
    --   1. counter: How long has the button been stable?
    --   2. stable: Have we already generated a pulse for this press?
    -- ========================================================================
    type debounce_t is record
        counter : unsigned(15 downto 0);  -- Counts stable samples
        stable  : std_logic;              -- Flag to prevent multiple pulses
    end record;
    
    -- Create separate debounce state for each of the 5 buttons
    signal left_db, right_db, up_db, down_db, center_db : debounce_t := ((others=>'0'), '0');
    
    -- ========================================================================
    -- Debounce Procedure
    -- ========================================================================
    -- This is the core debouncing logic used by all 5 buttons
    -- It's like a reusable function that each button calls
    -- ========================================================================
    procedure debounce(
        btn         : in  std_logic;      -- Raw button input (noisy)
        signal db   : inout debounce_t;   -- Button's state (counter + stable flag)
        signal pulse: out std_logic       -- Clean pulse output
    ) is
    begin
        pulse <= '0';  -- Default: no pulse (only goes high for one clock cycle)
        
        -- --------------------------------------------------------------------
        -- Button is Currently Pressed (HIGH)
        -- --------------------------------------------------------------------
        if btn = '1' then
            
            -- If we haven't counted to 50 yet, keep counting
            if db.counter < Maxdebounces then
                db.counter <= db.counter + 1;  -- Increment: "still waiting..."
                
            -- Button has been stable for 50ms!
            else
                -- Only generate pulse if this is the FIRST time we've been stable
                -- This prevents holding the button from creating multiple pulses
                if db.stable = '0' then
                    pulse <= '1';  -- Generate ONE clean pulse (1ms duration)
                end if;
                
                db.stable <= '1';  -- Mark as stable (no more pulses until release)
            end if;
            
        -- --------------------------------------------------------------------
        -- Button is Released (LOW)
        -- --------------------------------------------------------------------
        else
            db.counter <= (others=>'0');  -- Reset counter to 0
            db.stable  <= '0';            -- Reset stable flag (ready for next press)
        end if;
        
    end procedure;
    
begin
    
    -- ========================================================================
    -- Main Debouncing Process
    -- ========================================================================
    -- Runs at 1 kHz (every 1ms) to sample all 5 buttons
    -- Each button gets processed independently using the debounce procedure
    -- ========================================================================
    process(slow_clk)
    begin
        if rising_edge(slow_clk) then  -- Execute every 1ms
            
            -- Process all 5 buttons in parallel
            -- Each button maintains its own independent debounce state
            debounce(btnl, left_db,   LEFT_OUT);    -- Left button
            debounce(btnr, right_db,  RIGHT_OUT);   -- Right button
            debounce(btnu, up_db,     UP_OUT);      -- Up button
            debounce(btnd, down_db,   DOWN_OUT);    -- Down button
            debounce(btnc, center_db, CENTER_OUT);  -- Center button
            
        end if;
    end process;
    
end architecture Behavioral;