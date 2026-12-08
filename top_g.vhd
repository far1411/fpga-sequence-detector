library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity TOP_G is
    port(
        clk   : in  std_logic;
        btnl  : in  std_logic;  -- LEFT  = 4
        btnr  : in  std_logic;  -- RIGHT = 2
        btnu  : in  std_logic;  -- UP    = 1
        btnd  : in  std_logic;  -- DOWN  = 3
        btnc  : in  std_logic;  -- CENTER RESET
        led   : out std_logic_vector(7 downto 0)
    );
end entity TOP_G;

architecture Behavioral of TOP_G is
    
    -- Internal signals
    signal slow_clk     : std_logic;
    signal Blinking_clk : std_logic;
    signal LEFT_OUT     : std_logic;
    signal RIGHT_OUT    : std_logic;
    signal UP_OUT       : std_logic;
    signal DOWN_OUT     : std_logic;
    signal CENTER_OUT   : std_logic;
    signal Number       : integer range 0 to 4 := 0;
    signal MATCH_FOUND  : std_logic;
    signal locked       : std_logic;
    signal curr_state   : integer range 0 to 5;
    signal initialized  : std_logic;
    
    -- Component declarations
    component clock_divider is
        port(
            clk          : in  std_logic;
            slow_clk     : out std_logic;
            Blinking_clk : out std_logic
        );
    end component;
    
    component debouncer is
        port(
            slow_clk   : in  std_logic;
            btnl       : in  std_logic;
            btnr       : in  std_logic;
            btnu       : in  std_logic;
            btnd       : in  std_logic;
            btnc       : in  std_logic;
            LEFT_OUT   : out std_logic;
            RIGHT_OUT  : out std_logic;
            UP_OUT     : out std_logic;
            DOWN_OUT   : out std_logic;
            CENTER_OUT : out std_logic
        );
    end component;
    
    component FSM_MAIN is
        port(
            clk         : in  std_logic;
            reset       : in  std_logic;
            Number      : in  integer range 0 to 4;
            MATCH_FOUND : out std_logic;
            locked      : out std_logic;
            state_out   : out integer range 0 to 5;
            initialized : out std_logic
        );
    end component;
    
begin
    
    -- Clock divider instance
    clk_div : clock_divider
        port map(
            clk          => clk,
            slow_clk     => slow_clk,
            Blinking_clk => Blinking_clk
        );
    
    -- Single debouncer instance (handles all 5 buttons)
    DEBBY_ALL : debouncer
        port map(
            slow_clk   => slow_clk,
            btnl       => btnl,
            btnr       => btnr,
            btnu       => btnu,
            btnd       => btnd,
            btnc       => btnc,
            LEFT_OUT   => LEFT_OUT,
            RIGHT_OUT  => RIGHT_OUT,
            UP_OUT     => UP_OUT,
            DOWN_OUT   => DOWN_OUT,
            CENTER_OUT => CENTER_OUT
        );
    
    -- FSM controller instance
    fsm : FSM_MAIN
        port map(
            clk         => slow_clk,
            reset       => CENTER_OUT,
            Number      => Number,
            MATCH_FOUND => MATCH_FOUND,
            locked      => locked,
            state_out   => curr_state,
            initialized => initialized
        );
    
    -- Number encoding
    Number <= 4 when LEFT_OUT = '1' else
              2 when RIGHT_OUT = '1' else
              1 when UP_OUT = '1' else
              3 when DOWN_OUT = '1' else
              0;
    
    -- LED output logic with state progress
    process(MATCH_FOUND, locked, Blinking_clk, curr_state, CENTER_OUT, initialized)
    begin
        -- CENTER BUTTON PRESSED: Flash all LEDs (init or reset confirmation)
        if CENTER_OUT = '1' then
            led <= (others => '1');  -- All LEDs on when center pressed
            
        elsif locked = '1' then
            led <= "10101010";  -- lock pattern
            
        elsif MATCH_FOUND = '1' then
            -- Success: flash all LEDs
            if Blinking_clk = '1' then
                led <= (others => '1');
            else
                led <= (others => '0');
            end if;
        
        elsif initialized = '0' then
            -- Not initialized yet: all LEDs off
            led <= "00000000";
            
        else
            -- Show progress based on current state
            case curr_state is
                when 0 => led <= "00000000";  -- S0: waiting
                when 1 => led <= "10000001";  -- S1: first correct (4)
                when 2 => led <= "01000010";  -- S2: two correct (4-2)
                when 3 => led <= "00100100";  -- S3: three correct (4-2-2)
                when 4 => led <= "00011000";  -- S4: four correct (4-2-2-3)
                when others => led <= "00000000";
            end case;
        end if;
    end process;
    
end architecture Behavioral;