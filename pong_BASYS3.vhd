----------------------------------------------------------------------------------
-- Engineers: Gavin Handley, Hristyan Tsonchev
-- 
-- Create Date: 04/11/2026 12:35:49 PM
-- Design Name: pong
-- Project Name: Pong
-- Target Devices: BASYS 3
-- Description: Hardware wrapper for Pong
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity pong_BASYS3 is
    Port(
    sw      : in std_logic_vector(15 downto 0);
    clk     : in std_logic;
    btnC    : in std_logic;
    btnL    : in std_logic;
    btnR    : in std_logic;
    seg     : out std_logic_vector(6 downto 0);
    an      : out std_logic_vector(3 downto 0);
    JA      : out std_logic_vector(3 downto 3)
    );
end pong_BASYS3;

architecture pong_BASYS3_ARCH of pong_BASYS3 is

    component pong is
        Port(
            backgroundColor : in  std_logic_vector(2 downto 0);
            ballColor       : in  std_logic_vector(2 downto 0);
            clock           : in  std_logic;
            reset           : in  std_logic;
            moveLeft        : in  std_logic;
            moveRight       : in  std_logic;
            ledData         : out std_logic;
            anodes          : out std_logic_vector(3 downto 0);
            segs            : out std_logic_vector(6 downto 0)
        );
    end component;
begin

    PONG_INST : pong
        port map(
            backgroundColor => sw(2 downto 0),
            ballColor       => sw(15 downto 13),
            clock           => clk,
            reset           => btnC,
            moveLeft        => btnL,
            moveRight       => btnR,
            ledData         => JA(3),
            anodes          => an,
            segs            => seg
        );
        
end pong_BASYS3_ARCH;
