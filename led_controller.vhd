library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ============================================================================
-- LED Controller Module
-- ============================================================================
-- Controls the 8 LEDs on the FPGA board to provide visual feedback:
--   - Shows progress through the passcode sequence (custom patterns)
--   - Flashes all LEDs when CENTER button is pressed (confirmation)
--   - Shows alternating pattern when locked out (10 wrong tries)
--   - Blinks all LEDs when passcode is matched (celebration!)
--   - Stays dark until initialized (press CENTER to wake up)
-- ============================================================================

entity LED_controller is
    port(
        MATCH_FOUND  : in  std_logic;                    -- HIGH when passcode is correct
        locked       : in  std_logic;                    -- HIGH when locked out (10 wrong tries)
        Blinking_clk : in  std_logic;                    -- ~2 Hz clock for blinking effect
        curr_state   : in  integer range 0 to 5;         -- Current FSM state (0=S0, 1=S1, etc.)
        CENTER_OUT   : in  std_logic;                    -- HIGH when CENTER button is pressed
        initialized  : in  std_logic;                    -- HIGH after first CENTER press
        led          : out std_logic_vector(7 downto 0)  -- 8 LED outputs (bit 7 = leftmost LED)
    );
end entity LED_controller;

architecture Behavioral of LED_controller is
    -- Preserve this module as a separate block in synthesis (don't flatten it)
    attribute keep_hierarchy : string;
    attribute keep_hierarchy of Behavioral : architecture is "yes";
begin
    
    -- ========================================================================
    -- LED Output Logic
    -- ========================================================================
    -- This process runs whenever any input signal changes (combinational logic)
    -- Priority order matters! First condition that's true wins.
    -- ========================================================================
    process(MATCH_FOUND, locked, Blinking_clk, curr_state, CENTER_OUT, initialized)
    begin
        
        -- ====================================================================
        -- Priority 1: CENTER BUTTON FLASH (Highest Priority)
        -- ====================================================================
        -- When user presses CENTER (init or reset), flash all LEDs briefly
        -- This gives instant visual feedback that the button press was registered
        -- ====================================================================
        if CENTER_OUT = '1' then
            led <= (others => '1');  -- All 8 LEDs ON (11111111)
            
        -- ====================================================================
        -- Priority 2: LOCKED STATE (Security Warning)
        -- ====================================================================
        -- After 10 wrong attempts, show alternating LED pattern
        -- This clearly indicates the system is locked and won't accept inputs
        -- ====================================================================
        elsif locked = '1' then
            led <= "10101010";  -- Alternating pattern (looks like: ■ □ ■ □ ■ □ ■ □)
            
        -- ====================================================================
        -- Priority 3: SUCCESS BLINKING (Celebration!)
        -- ====================================================================
        -- When passcode is matched, blink all LEDs at ~2 Hz
        -- This creates an eye-catching celebration effect
        -- ====================================================================
        elsif MATCH_FOUND = '1' then
            if Blinking_clk = '1' then
                led <= (others => '1');  -- All LEDs ON during high half of Blinking_clk
            else
                led <= (others => '0');  -- All LEDs OFF during low half of Blinking_clk
            end if;
            -- Result: LEDs blink on/off every ~420ms (very visible!)
        
        -- ====================================================================
        -- Priority 4: NOT INITIALIZED (Waiting for Wake-Up)
        -- ====================================================================
        -- Before first CENTER press, keep all LEDs off
        -- This indicates the system is sleeping/waiting to be initialized
        -- ====================================================================
        elsif initialized = '0' then
            led <= "00000000";  -- All LEDs off (dark board = not ready)
            
        -- ====================================================================
        -- Priority 5: NORMAL OPERATION (Show Progress)
        -- ====================================================================
        -- Display custom LED patterns based on current state
        -- Each pattern is unique so user can see their progress visually
        -- ====================================================================
        else
            case curr_state is
                
                -- S0: Waiting for first input (LEFT button)
                when 0 => led <= "00000000";  -- All dark (□ □ □ □ □ □ □ □)
                
                -- S1: Got LEFT (4), need RIGHT (2)
                -- Pattern: edges light up
                when 1 => led <= "10000001";  -- (■ □ □ □ □ □ □ ■)
                
                -- S2: Got LEFT-RIGHT (4-2), need RIGHT again (2)
                -- Pattern: move inward
                when 2 => led <= "01000010";  -- (□ ■ □ □ □ □ ■ □)
                
                -- S3: Got LEFT-RIGHT-RIGHT (4-2-2), need DOWN (3)
                -- Pattern: continue inward
                when 3 => led <= "00100100";  -- (□ □ ■ □ □ ■ □ □)
                
                -- S4: Got LEFT-RIGHT-RIGHT-DOWN (4-2-2-3), need UP (1)
                -- Pattern: center LEDs (almost there!)
                when 4 => led <= "00011000";  -- (□ □ □ ■ ■ □ □ □)
                
                -- S5 is handled by MATCH_FOUND condition above (blinking)
                -- Any other state (shouldn't happen): default to all off
                when others => led <= "00000000";
                
            end case;
        end if;
        
    end process;
    
    -- ========================================================================
    -- Visual Pattern Summary:
    -- ========================================================================
    -- S0: 00000000 → Dark (waiting)
    -- S1: 10000001 → Edges (got first button)
    -- S2: 01000010 → Moving inward (halfway through)
    -- S3: 00100100 → Getting closer (almost there!)
    -- S4: 00011000 → Center (one button away from success!)
    -- S5: BLINKING → All LEDs flashing (YOU WIN!)
    -- ========================================================================
    
end architecture Behavioral;