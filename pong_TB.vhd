----------------------------------------------------------------------------------
-- Engineers: Gavin Handley, Hristyan Tsonchev
-- 
-- Create Date: 04/11/2026 12:35:49 PM
-- Design Name: pong
-- Project Name: Pong
-- Target Devices: BASYS 3
-- Description: Testbench for pong
-- 
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Pong_Final_TB is
end Pong_Final_TB;

architecture sim of Pong_Final_TB is

    -- Component Declaration
    component pong
        Port(
            backgroundColor : in std_logic_vector(2 downto 0);
            ballColor       : in std_logic_vector(2 downto 0);
            clock           : in std_logic;
            reset           : in std_logic;
            moveLeft        : in std_logic;
            moveRight       : in std_logic;
            ledData         : out std_logic;
            anodes          : out std_logic_vector(3 downto 0);
            segs            : out std_logic_vector(6 downto 0)
        );
    end component;

    -- Signal Declarations
    signal clk_tb        : std_logic := '0';
    signal reset_tb      : std_logic := '0';
    signal bg_color_tb   : std_logic_vector(2 downto 0) := "001"; -- Blue Background
    signal ball_color_tb : std_logic_vector(2 downto 0) := "010"; -- Green Ball
    signal moveLeft_tb   : std_logic := '0';
    signal moveRight_tb  : std_logic := '0';
    
    signal ledData_tb    : std_logic;
    signal anodes_tb     : std_logic_vector(3 downto 0);
    signal segs_tb       : std_logic_vector(6 downto 0);

    constant CLK_PERIOD : time := 10 ns; 

begin

    uut: pong
    port map (
        backgroundColor => bg_color_tb,
        ballColor       => ball_color_tb,
        clock           => clk_tb,
        reset           => reset_tb,
        moveLeft        => moveLeft_tb,
        moveRight       => moveRight_tb,
        ledData         => ledData_tb,
        anodes          => anodes_tb,
        segs            => segs_tb
    );

    clk_tb <= not clk_tb after CLK_PERIOD/2;

stim_proc: process
    begin		
        report "Starting Simulation: System Reset";
        reset_tb <= '1';
        wait for 1 us;
        reset_tb <= '0';
        wait for 1 ms; 

        for i in 1 to 9 loop
            moveLeft_tb <= '1';
            wait for 35 ms;  
            moveLeft_tb <= '0';
            wait for 35 ms;  
        end loop;

        for i in 1 to 2 loop
            moveRight_tb <= '1';
            wait for 35 ms; 
            moveRight_tb <= '0';
            wait for 35 ms;
        end loop;
        wait for 20 ms;
    end process;

end sim;