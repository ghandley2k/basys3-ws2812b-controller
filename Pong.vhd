----------------------------------------------------------------------------------
-- Engineers: Gavin Handley, Hristyan Tsonchev
-- 
-- Create Date: 04/11/2026 12:35:49 PM
-- Design Name: pong
-- Project Name: Pong
-- Target Devices: BASYS 3
-- Description: Drives an LED strip to output a ball color on one LED and a background
-- color for all other LEDs. Activating move left will shift the ball LED to the left
-- and move right will move the ball LED to the right. Attempting to move the ball off
-- the LED strip will cause the ball to loop to the other side. The left most seven
-- segment display shows the decimal value of the 3-bit binary ball color selection.
-- The righ most seven segment displays the decimal value of the 3-bit binary background
-- color.
-- 
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.pong_package.all;

entity pong is
    Port(
        backgroundColor         : in std_logic_vector(2 downto 0);
        ballColor               : in std_logic_vector(2 downto 0);
        clock                   : in std_logic;
        reset                   : in std_logic;
        moveLeft                : in std_logic;
        moveRight               : in std_logic;
        ledData                 : out std_logic;
        anodes                  : out std_logic_vector(3 downto 0);
        segs                    : out std_logic_vector(6 downto 0)
    );
end pong;

architecture pong_ARCH of pong is

    signal ledMatrix    : std_logic_vector(7 downto 0);
    
    -- LED control signals ------------------------------------------------------------
    -- color signals
    signal ballColor24        : std_logic_vector(23 downto 0);
    signal backgroundColor24  : std_logic_vector(23 downto 0);

    signal ledFrame     : std_logic_vector(191 downto 0);
    
    signal currentBit   : std_logic;
    
    -- LED output control
    signal dataControl  : std_logic := '0';
    
    -- state machine
    type states_t is (IDLE, SEND_HIGH, SEND_LOW, NEXT_BIT, RESET_LED);
    signal currentState : states_t := IDLE;
    signal nextState    : states_t := IDLE;

    -- timing and indexing
    signal bitIndex     : integer range 0 to 191 := 191;
    signal bitTimer     : integer range 0 to 125 := 0;
    signal resetTimer   : integer range 0 to 30005 := 0;
    
    -- counts are based on a 100MHz clock speed (10ns period)
    constant ACTIVE         : std_logic := '1';
    constant T0H_COUNT      : integer := 40;
    constant T1H_COUNT      : integer := 80;
    constant BIT_TOTAL      : integer := 125;
    constant RESET_COUNT    : integer := 30000; -- Increased to 300us
    -----------------------------------------------------------------------------------
    
    -- seven segment driver signal and component --------------------------------------
    component SevenSegmentDriver is
        port(
            reset       : in std_logic;
            clock       : in std_logic;
            digit3      : in std_logic_vector(3 downto 0);
            digit2      : in std_logic_vector(3 downto 0);
            digit1      : in std_logic_vector(3 downto 0);
            digit0      : in std_logic_vector(3 downto 0);
            blank3      : in std_logic;
            blank2      : in std_logic;
            blank1      : in std_logic;
            blank0      : in std_logic;
            sevenSegs   : out std_logic_vector(6 downto 0);
            anodes      :    out std_logic_vector(3 downto 0)
        );
    end component;
    signal digit3_sig : std_logic_vector(3 downto 0);
    signal digit2_sig : std_logic_vector(3 downto 0);
    signal digit1_sig : std_logic_vector(3 downto 0);
    signal digit0_sig : std_logic_vector(3 downto 0);
    signal blank3_sig : std_logic;
    signal blank2_sig : std_logic;
    signal blank1_sig : std_logic;
    signal blank0_sig : std_logic;
    -----------------------------------------------------------------------------------
    -- Debouncing signals -------------------------------------------------------------
    signal moveLeftDebounce         : std_logic := '0';
    signal moveRightDebounce        : std_logic := '0';    
    signal moveLeftDebounceEdge     : std_logic := '0';
    signal moveRightDebounceEdge    : std_logic := '0';
    signal leftHistory              : std_logic_vector(5 downto 0) := (others => '0');
    signal rightHistory             : std_logic_vector(5 downto 0) := (others => '0');
    signal sampleEnable             : std_logic := '0';
    constant SAMPLE_COUNT_MAX : integer := 500000; -- 5 ms @ 100 MHz
    -----------------------------------------------------------------------------------
    -- Syncro signals -----------------------------------------------------------------
    signal moveLeftUnsafe        : std_logic := '0';
    signal moveRightUnsafe       : std_logic := '0';
    signal moveLeftSync             : std_logic := '0';
    signal moveRightSync            : std_logic := '0';
    signal ballColorUnsafe       : std_logic_vector(2 downto 0) := (others => '0');
    signal backgroundColorUnsafe : std_logic_vector(2 downto 0) := (others => '0');
    signal ballColorSync         : std_logic_vector(2 downto 0) := (others => '0');
    signal backgroundColorSync   : std_logic_vector(2 downto 0) := (others => '0');
    -----------------------------------------------------------------------------------

begin

    --Syncro chains --------------------------------------------------------------------
    SYNC_CHAIN_LEFT : process(reset, clock)
    begin
        if (reset = ACTIVE) then
            moveLeftSync   <= not ACTIVE;
            moveLeftUnsafe <= not ACTIVE;
        elsif rising_edge(clock) then
            moveLeftSync   <= moveLeftUnsafe;
            moveLeftUnsafe <= moveLeft;
        end if;
    end process;
    
    SYNC_CHAIN_RIGHT : process(reset, clock)
    begin
        if (reset = ACTIVE) then
            moveRightSync   <= not ACTIVE;
            moveRightUnsafe <= not ACTIVE;
        elsif rising_edge(clock) then
            moveRightSync   <= moveRightUnsafe;
            moveRightUnsafe <= moveRight;
        end if;
    end process;
    
    SYNC_CHAIN_BALL_COLOR : process(reset, clock)
    begin
        if (reset = ACTIVE) then
            ballColorSync   <= (others => not ACTIVE);
            ballColorUnsafe <= (others => not ACTIVE);
        elsif rising_edge(clock) then
            ballColorSync   <= ballColorUnsafe;
            ballColorUnsafe <= ballColor;
        end if;
    end process;
    
    SYNC_CHAIN_BACKGROUND_COLOR : process(reset, clock)
    begin
        if (reset = ACTIVE) then
            backgroundColorSync   <= (others => not ACTIVE);
            backgroundColorUnsafe <= (others => not ACTIVE);
        elsif rising_edge(clock) then
            backgroundColorSync   <= backgroundColorUnsafe;
            backgroundColorUnsafe <= backgroundColor;
        end if;
    end process;
    -----------------------------------------------------------------------------------

    -- asigning signals for seven segment driver
    digit3_sig <= '0' & ballColorSync;
    digit2_sig <= "0000";
    digit1_sig <= "0000";
    digit0_sig <= '0' & backgroundColorSync;
    
    blank3_sig <= '0';
    blank2_sig <= '1';
    blank1_sig <= '1';
    blank0_sig <= '0';
    
    SEVEN_SEG_DRIVE: SevenSegmentDriver
    port map(
        reset     => reset,
        clock     => clock,
        digit3    => digit3_sig,
        digit2    => digit2_sig,
        digit1    => digit1_sig,
        digit0    => digit0_sig,
        blank3    => blank3_sig,
        blank2    => blank2_sig,
        blank1    => blank1_sig,
        blank0    => blank0_sig,
        sevenSegs => segs,
        anodes    => anodes
    );
    
    ledFrame <= make_led_frame(ledMatrix, ballColor24, backgroundColor24);
    
    -- Color assignments
    ballColor24       <= color_to_grb24(ballColorSync);
    backgroundColor24 <= color_to_grb24(backgroundColorSync);
    
    -- current bit being transmited
    currentBit <= ledFrame(bitIndex);
    
    -- Output to LED strip
    ledData <= dataControl;
    
    -- Movement Logic -----------------------------------------------------------------
    MOVE_BALL: process(clock, reset)
    begin
        if (reset = ACTIVE) then
            ledMatrix <= "00000001";
        elsif rising_edge(clock) then
            if (moveLeftDebounce = '1' and moveLeftDebounceEdge = '0') then
                ledMatrix <= ledMatrix(6 downto 0) & ledMatrix(7);
            elsif (moveRightDebounce = '1' and moveRightDebounceEdge = '0') then
                ledMatrix <= ledMatrix(0) & ledMatrix(7 downto 1);
            end if;
        end if;
    end process;
    
    DEBOUNCE_LEFT : process(reset, clock)
        variable nextHistory : std_logic_vector(5 downto 0);
    begin
        if reset = ACTIVE then
            leftHistory <= "000000";
            moveLeftDebounce <= '0';
        elsif rising_edge(clock) then
            if sampleEnable = ACTIVE then
                nextHistory := leftHistory(4 downto 0) & moveLeftSync;
                leftHistory <= nextHistory;
    
                if nextHistory = "111111" then
                    moveLeftDebounce <= '1';
                elsif nextHistory = "000000" then
                    moveLeftDebounce <= '0';
                end if;
            end if;
        end if;
    end process;
    
    DEBOUNCE_RIGHT : process(reset, clock)
        variable nextHistory : std_logic_vector(5 downto 0);
    begin
        if reset = ACTIVE then
            rightHistory <= "000000";
            moveRightDebounce <= '0';
        elsif rising_edge(clock) then
            if sampleEnable = ACTIVE then
                nextHistory := rightHistory(4 downto 0) & moveRightSync;
                rightHistory <= nextHistory;
    
                if nextHistory = "111111" then
                    moveRightDebounce <= '1';
                elsif nextHistory = "000000" then
                    moveRightDebounce <= '0';
                end if;
            end if;
        end if;
    end process;
    
    DEBOUNCE_EDGE : process(reset, clock)
    begin
        if reset = ACTIVE then
            moveLeftDebounceEdge  <= '0';
            moveRightDebounceEdge <= '0';
        elsif rising_edge(clock) then
            moveLeftDebounceEdge  <= moveLeftDebounce;
            moveRightDebounceEdge <= moveRightDebounce;
        end if;
    end process;
    
    SAMPLE_TIMER : process(reset, clock)
        variable sampleCount : integer range 0 to SAMPLE_COUNT_MAX := 0;
    begin
        if reset = ACTIVE then
            sampleCount  := 0;
            sampleEnable <= '0';
    
        elsif rising_edge(clock) then
            if sampleCount = SAMPLE_COUNT_MAX then
                sampleCount  := 0;
                sampleEnable <= '1';   -- pulse for 1 clock cycle
            else
                sampleCount  := sampleCount + 1;
                sampleEnable <= '0';
            end if;
        end if;
    end process;
    -----------------------------------------------------------------------------------

    -- State Machine
    STATE_REGISTER: process(clock, reset)
    begin
        if reset = ACTIVE then
            currentState <= IDLE;
        elsif rising_edge(clock) then
            currentState <= nextState;
        end if;
    end process;

    STATE_TRANSITION: process(currentState, currentBit, bitTimer, bitIndex, resetTimer)
    begin
        case currentState is
            when IDLE =>
                nextState <= SEND_HIGH;
                
            when SEND_HIGH =>
                if currentBit = '0' then
                    if bitTimer >= (T0H_COUNT - 1) then
                        nextState <= SEND_LOW;
                    else
                        nextState <= SEND_HIGH;
                    end if;
                else
                    if bitTimer >= (T1H_COUNT - 1) then
                        nextState <= SEND_LOW;
                    else
                        nextState <= SEND_HIGH;
                    end if;
                end if;
                
            when SEND_LOW =>
                if bitTimer >= (BIT_TOTAL - 1) then
                    nextState <= NEXT_BIT;
                else
                    nextState <= SEND_LOW;
                end if;
                
            when NEXT_BIT =>
                if bitIndex = 0 then
                    nextState <= RESET_LED;
                else
                    nextState <= SEND_HIGH;
                end if;
                
            when RESET_LED =>
                if resetTimer >= (RESET_COUNT - 1) then
                    nextState <= IDLE;
                else
                    nextState <= RESET_LED;
                end if;
                
            when others =>
                nextState <= IDLE;
        end case;
    end process;

    -- controls bitIndex
    BIT_INDEX: process(clock, reset)
    begin
        if reset = ACTIVE then
            bitIndex <= 191;
        elsif rising_edge(clock) then
            case currentState is
                when IDLE =>
                    bitIndex <= 191;
                when NEXT_BIT =>
                    if bitIndex > 0 then
                        bitIndex <= bitIndex - 1;
                    else
                        bitIndex <= 191;
                    end if;
                when others =>
                    bitIndex <= bitIndex;
            end case;
        end if;
    end process;

    -- controls bitTimer
    BIT_TIMER: process(clock, reset)
    begin
        if reset = ACTIVE then
            bitTimer <= 0;
        elsif rising_edge(clock) then
            case currentState is
                when IDLE =>
                    bitTimer <= 0;
                when SEND_HIGH =>
                    bitTimer <= bitTimer + 1;
                when SEND_LOW =>
                    bitTimer <= bitTimer + 1;
                when NEXT_BIT =>
                    bitTimer <= 0;
                when RESET_LED =>
                    bitTimer <= 0;
                when others =>
                    bitTimer <= 0;
            end case;
        end if;
    end process;

    -- controls resetTimer
    RESET_TIMER: process(clock, reset)
    begin
        if reset = ACTIVE then
            resetTimer <= 0;
        elsif rising_edge(clock) then
            case currentState is
                when RESET_LED =>
                    resetTimer <= resetTimer + 1;
                when others =>
                    resetTimer <= 0;
            end case;
        end if;
    end process;

    -- controls dataControl
    BIT_STATE: process(currentState)
    begin
        case currentState is
            when SEND_HIGH =>
                dataControl <= '1';
            when others =>
                dataControl <= '0';
        end case;
    end process;
    
end pong_ARCH;