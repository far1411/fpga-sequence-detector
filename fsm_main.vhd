library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ============================================================================
-- Finite State Machine (FSM) - The Brain of the Passcode System
-- ============================================================================
-- This module detects the correct button sequence: LEFT-RIGHT-RIGHT-DOWN-UP
-- (Encoded as: 4-2-2-3-1)
--
-- Features:
--   - 6 states (S0 through S5) representing progress through the sequence
--   - Initialization requirement (must press CENTER to start)
--   - Lock-out after 10 wrong attempts for security
--   - Smart restart logic (pressing LEFT restarts from S1 at any point)
-- ============================================================================

entity FSM_MAIN is
    port(
        clk         : in  std_logic;                    -- 1 kHz clock from clock_divider
        reset       : in  std_logic;                    -- CENTER button (init or reset)
        Number      : in  integer range 0 to 4;         -- Encoded button press (0=none, 1-4=buttons)
        MATCH_FOUND : out std_logic;                    -- HIGH when passcode is correct
        locked      : out std_logic;                    -- HIGH after 10 wrong attempts
        state_out   : out integer range 0 to 5;         -- Current state for LED display
        initialized : out std_logic                     -- HIGH after first CENTER press
    );
end entity FSM_MAIN;

architecture Behavioral of FSM_MAIN is
    
    -- ========================================================================
    -- State Type Definition
    -- ========================================================================
    -- Six states representing progress through the passcode sequence
    -- ========================================================================
    type state_t is (S0, S1, S2, S3, S4, S5);
    signal state : state_t := S0;  -- Start in S0 (waiting for first input)
    
    -- ========================================================================
    -- Internal Signals
    -- ========================================================================
    -- These internal versions allow us to read back output values in our logic
    -- (VHDL doesn't let you read output ports directly)
    -- ========================================================================
    signal MATCH_FOUND_int  : std_logic := '0';  -- Internal match flag
    signal locked_int       : std_logic := '0';  -- Internal lock flag
    signal count            : integer range 0 to 10 := 0;  -- Tracks total inputs (for lock-out)
    signal initialized_int  : std_logic := '0';  -- Internal init flag (starts at 0)
  
begin
    
    -- ========================================================================
    -- Output Assignments
    -- ========================================================================
    -- Connect internal signals to output ports
    -- ========================================================================
    MATCH_FOUND <= MATCH_FOUND_int;
    locked      <= locked_int;
    initialized <= initialized_int;
    
    -- ========================================================================
    -- State to Integer Conversion
    -- ========================================================================
    -- Converts the state type to an integer so LED_controller can display
    -- progress on the LEDs. This is like translating state names to numbers.
    -- ========================================================================
    with state select
        state_out <= 0 when S0,  -- Waiting for sequence start
                     1 when S1,  -- Got: 4
                     2 when S2,  -- Got: 4-2
                     3 when S3,  -- Got: 4-2-2
                     4 when S4,  -- Got: 4-2-2-3
                     5 when S5;  -- Got: 4-2-2-3-1 (SUCCESS!)
    
    -- ========================================================================
    -- Main FSM Process
    -- ========================================================================
    -- This is where all the magic happens! Runs on every 1 kHz clock edge.
    -- ========================================================================
    process(clk)
    begin
        if rising_edge(clk) then
            
            -- ================================================================
            -- Priority 1: CENTER BUTTON PRESSED (Initialize or Reset)
            -- ================================================================
            if reset = '1' then
                
                -- First time pressing CENTER (system just powered on)
                if initialized_int = '0' then
                    initialized_int <= '1';  -- Unlock the system, ready to play!
                    -- Don't reset anything else - just initialize
                    
                -- Subsequent CENTER presses (user wants to reset/try again)
                else
                    state           <= S0;   -- Go back to waiting for first input
                    MATCH_FOUND_int <= '0';  -- Clear success flag
                    locked_int      <= '0';  -- Clear lock (give them another chance)
                    count           <= 0;    -- Reset input counter
                end if;
                
            -- ================================================================
            -- Priority 2: Normal Operation (Process Button Inputs)
            -- ================================================================
            -- Only process inputs if:
            --   1. System is initialized (CENTER was pressed at least once)
            --   2. System is not locked out
            --   3. A button was actually pressed (Number ≠ 0)
            -- ================================================================
            elsif initialized_int = '1' and locked_int = '0' and Number /= 0 then
                
                -- ------------------------------------------------------------
                -- Security: Lock Out After 10 Wrong Attempts
                -- ------------------------------------------------------------
                -- If this is the 10th input (count=9) and they haven't matched yet,
                -- lock the system to prevent brute-force guessing
                -- ------------------------------------------------------------
                if (count = 9) and (MATCH_FOUND_int = '0') then
                    locked_int <= '1';  -- Lock it down! Game over.
                else
                    count <= count + 1;  -- Increment input counter (1st, 2nd, 3rd...)
                end if;
                
                -- ------------------------------------------------------------
                -- State Machine Logic - The Passcode Detector
                -- ------------------------------------------------------------
                -- Each state checks for the next correct button in the sequence
                -- Wrong button? Go back to S0 (except LEFT restarts at S1)
                -- ------------------------------------------------------------
                case state is
                    
                    -- ========================================================
                    -- S0: Waiting for Sequence Start (Need LEFT = 4)
                    -- ========================================================
                    when S0 =>
                        if Number = 4 then 
                            state <= S1;  -- Correct! Move to next state
                        end if;
                        -- Any other button: stay in S0 (keep waiting)
                    
                    -- ========================================================
                    -- S1: Got LEFT, Need RIGHT (= 2)
                    -- ========================================================
                    when S1 =>
                        if Number = 2 then 
                            state <= S2;  -- Correct! Next state
                        elsif Number = 4 then 
                            state <= S1;  -- Pressed LEFT again, restart sequence here
                        else 
                            state <= S0;  -- Wrong button, back to start
                        end if;
                    
                    -- ========================================================
                    -- S2: Got LEFT-RIGHT, Need RIGHT Again (= 2)
                    -- ========================================================
                    when S2 =>
                        if Number = 2 then 
                            state <= S3;  -- Correct! Moving forward
                        elsif Number = 4 then 
                            state <= S1;  -- LEFT pressed, restart from S1
                        else 
                            state <= S0;  -- Wrong, back to start
                        end if;
                    
                    -- ========================================================
                    -- S3: Got LEFT-RIGHT-RIGHT, Need DOWN (= 3)
                    -- ========================================================
                    when S3 =>
                        if Number = 3 then 
                            state <= S4;  -- Correct! Almost there!
                        elsif Number = 4 then 
                            state <= S1;  -- LEFT pressed, restart from S1
                        else 
                            state <= S0;  -- Wrong, start over
                        end if;
                    
                    -- ========================================================
                    -- S4: Got LEFT-RIGHT-RIGHT-DOWN, Need UP (= 1)
                    -- ========================================================
                    -- This is the final test! One more correct button for success
                    -- ========================================================
                    when S4 =>
                        if Number = 1 then
                            state           <= S5;   -- SUCCESS! Go to victory state
                            MATCH_FOUND_int <= '1';  -- Set success flag (triggers LED blink)
                        elsif Number = 4 then 
                            state <= S1;  -- LEFT pressed, restart from S1
                        else 
                            state <= S0;  -- Wrong, back to the beginning
                        end if;
                    
                    -- ========================================================
                    -- S5: Success State (Passcode Matched!)
                    -- ========================================================
                    -- Stay here forever until CENTER button resets
                    -- MATCH_FOUND stays high, triggering the LED celebration
                    -- ========================================================
                    when S5 =>
                        MATCH_FOUND_int <= '1';  -- Keep success flag high
                        state           <= S5;   -- Stay in victory state
                        
                end case;
                
            end if;
        end if;
    end process;
    
end architecture Behavioral;