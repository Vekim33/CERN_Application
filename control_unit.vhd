----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 01/17/2025 03:37:07 PM
-- Design Name: 
-- Module Name: control_unit - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity control_unit is
  Port (
        CLK100MHZ   : IN   STD_LOGIC;
        CPU_RESETN  : IN   STD_LOGIC;
      
        UART_TXD    : OUT  STD_LOGIC;
        
        ROW         : OUT STD_LOGIC_VECTOR(3 DOWNTO 0);
        COLUMN      : IN STD_LOGIC_VECTOR(3 DOWNTO 0);
        
        
        OLED_CSN   : OUT   STD_LOGIC;
        OLED_SDA   : OUT   STD_LOGIC;
        OLED_RES   : OUT   STD_LOGIC;
        OLED_DC    : OUT   STD_LOGIC;
        OLED_SCLK  : OUT   STD_LOGIC;

        
        ACL_CSN    : OUT  STD_LOGIC;
        ACL_MOSI   : OUT  STD_LOGIC;
        ACL_MISO   : IN   STD_LOGIC;
        ACL_SCLK   : OUT  STD_LOGIC;
        
        LED        : OUT STD_LOGIC_VECTOR(15 DOWNTO 0)
         );
end control_unit;

architecture Behavioral of control_unit is

      -- internal entity registers
      SIGNAL ACL_DATA  : STD_LOGIC_VECTOR(7 DOWNTO 0);
      SIGNAL ACL_VALID : STD_LOGIC;
      SIGNAL ACL_DATA_SAMPLED : STD_LOGIC_VECTOR(7 DOWNTO 0);
      
      SIGNAL ROW_REG   : STD_LOGIC_VECTOR(3 DOWNTO 0);
      SIGNAL COLUMN_REG   : STD_LOGIC_VECTOR(3 DOWNTO 0);
      SIGNAL BTN_PRESSED : STD_LOGIC;
      
      SIGNAL DISP_DATA : STD_LOGIC_VECTOR(8191 DOWNTO 0);
      
      SIGNAL OLED_EN_REG   : STD_LOGIC;
      
begin

    acl : entity work.adxl362_master
        PORT MAP(CLK100MHZ  => CLK100MHZ,
                 CPU_RESETN => CPU_RESETN,
                 xdout      => ACL_DATA,
                 xvalid     => ACL_VALID,
                 ACL_CSN    => ACL_CSN,
                 ACL_MOSI   => ACL_MOSI,
                 ACL_MISO   => ACL_MISO,
                 ACL_SCLK   => ACL_SCLK);
                 
    keypad: entity work.keypad
        PORT MAP(CLK  => CLK100MHZ,
		         ROW => ROW,
		         COLUMN => COLUMN,
		         SEND_RDY => BTN_PRESSED);
		 
    uart: entity work.UART_TOP
        PORT MAP(CLK  => CLK100MHZ,
                 CPU_RESETN => CPU_RESETN,
                 UART_TXD => UART_TXD,
		         SEND_RDY => BTN_PRESSED);
		         
    lut : entity work.BIT2PIX
        PORT MAP(ACC_DATA => ACL_DATA_SAMPLED,
                 DISP_DATA => DISP_DATA);
                 
    oled : entity work.oled
        PORT MAP(CLK100MHZ  => CLK100MHZ,
        CPU_RESETN  => CPU_RESETN,
        OLED_CSN   => OLED_CSN,
        OLED_SDA   => OLED_SDA,
        OLED_RES    => OLED_RES,
        OLED_DC    => OLED_DC,
        OLED_SCLK  => OLED_SCLK,
        ACC_SAMPLE => OLED_EN_REG,
        ACC_DATA    => DISP_DATA);             
                 

    PROCESS (CLK100MHZ, CPU_RESETN, BTN_PRESSED)
    BEGIN
        IF CPU_RESETN = '0' THEN
            OLED_EN_REG <= '0';
            ACL_DATA_SAMPLED         <= (OTHERS=>'0');
        ELSIF rising_edge(CLK100MHZ) THEN
                OLED_EN_REG  <= BTN_PRESSED;
                IF BTN_PRESSED = '1' THEN
                    ACL_DATA_SAMPLED <= ACL_DATA;
                END IF;
        END IF;
    END PROCESS;
    
    LED(7 downto 0) <= ACL_DATA;
    LED(15 downto 8) <= ACL_DATA_SAMPLED;
   
    


end Behavioral;
