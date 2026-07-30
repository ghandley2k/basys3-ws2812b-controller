----------------------------------------------------------------------------------
-- Engineers: Gavin Handley, Hristyan Tsonchev
-- 
-- Create Date: 04/11/2026 12:35:49 PM
-- Design Name: pong
-- Project Name: Pong
-- Target Devices: BASYS 3
-- Description: Program that houses functions that convert 3 bit input into 24 bit
--              color code and takes the number of LEDs and creates the complete
--              bitstream for the project.
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

package pong_package is

    constant LED_COUNT      : integer := 8;
    constant LED_COLOR_BITS : integer := 24;
    constant FRAME_BITS     : integer := LED_COUNT * LED_COLOR_BITS;

    function color_to_grb24(
        colorIn : std_logic_vector(2 downto 0)
    ) return std_logic_vector;

    function make_led_frame(
        ledMatrix         : std_logic_vector(LED_COUNT-1 downto 0);
        ballColor24       : std_logic_vector(LED_COLOR_BITS-1 downto 0);
        backgroundColor24 : std_logic_vector(LED_COLOR_BITS-1 downto 0)
    ) return std_logic_vector;

end pong_package;


package body pong_package is

    function color_to_grb24(
        colorIn : std_logic_vector(2 downto 0)
    ) return std_logic_vector is
        variable result   : std_logic_vector(LED_COLOR_BITS-1 downto 0);
        variable redVal   : std_logic_vector(7 downto 0);
        variable greenVal : std_logic_vector(7 downto 0);
        variable blueVal  : std_logic_vector(7 downto 0);
    begin
        if colorIn(2) = '1' then
            redVal := "10101010";
        else
            redVal := "00000000";
        end if;

        if colorIn(1) = '1' then
            greenVal := "10101010";
        else
            greenVal := "00000000";
        end if;

        if colorIn(0) = '1' then
            blueVal := "10101010";
        else
            blueVal := "00000000";
        end if;

        result := greenVal & redVal & blueVal;
        return result;
    end function;

    function make_led_frame(
        ledMatrix         : std_logic_vector(LED_COUNT-1 downto 0);
        ballColor24       : std_logic_vector(LED_COLOR_BITS-1 downto 0);
        backgroundColor24 : std_logic_vector(LED_COLOR_BITS-1 downto 0)
    ) return std_logic_vector is
        variable result : std_logic_vector(FRAME_BITS-1 downto 0);
    begin
        for i in 0 to LED_COUNT-1 loop
            if ledMatrix(i) = '1' then
                result((i*LED_COLOR_BITS)+LED_COLOR_BITS-1 downto i*LED_COLOR_BITS) := ballColor24;
            else
                result((i*LED_COLOR_BITS)+LED_COLOR_BITS-1 downto i*LED_COLOR_BITS) := backgroundColor24;
            end if;
        end loop;

        return result;
    end function;

end pong_package;