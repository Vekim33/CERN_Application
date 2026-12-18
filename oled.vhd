----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 01/07/2025 12:13:11 PM
-- Design Name: 
-- Module Name: oled - Behavioral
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


LIBRARY ieee;

USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY oled IS
    PORT (
        CLK100MHZ   : IN  STD_LOGIC;
        CPU_RESETN  : IN  STD_LOGIC;
        OLED_CSN    : OUT STD_LOGIC;
        OLED_SDA    : OUT STD_LOGIC;
        OLED_RES    : OUT STD_LOGIC;
        OLED_DC     : OUT STD_LOGIC;
        OLED_SCLK   : OUT STD_LOGIC;
        ACC_SAMPLE  : IN  STD_LOGIC;
        ACC_DATA    : IN  STD_LOGIC_VECTOR(8191 DOWNTO 0)
        );
END ENTITY oled;

architecture serial_communication of oled is
    -- constants
    CONSTANT SCLK_PERIOD        : UNSIGNED(5 DOWNTO 0)          := "110010";     -- d'50
    CONSTANT FULL_INIT_LENGTH   : UNSIGNED                      := "11001111";      -- CONFIGURATION USES 208 BITS
    CONSTANT FULL_DISP_LENGTH   : UNSIGNED                      := "1111111111111111";
    
    
    -- TEST
    CONSTANT disp_data1 : STD_LOGIC_VECTOR(8191 DOWNTO 0) := (8191 DOWNTO 4097 => '1') &  '0' & (4095 DOWNTO 0 => '1'); 
    CONSTANT disp_data2 : STD_LOGIC_VECTOR(8191 DOWNTO 0) := (8191 DOWNTO 4352 => '1') & (4351 DOWNTO 4096 => '0') & (4095 DOWNTO 0 => '1'); 
    CONSTANT disp_data3 : STD_LOGIC_VECTOR(8191 DOWNTO 0) := (8191 DOWNTO 4480 => '1') & (4479 DOWNTO 4224 => '0') & (4223 DOWNTO 0 => '1');
    CONSTANT disp_data4 : STD_LOGIC_VECTOR(8191 DOWNTO 0) := (8191 DOWNTO 4360 => '1') & (4359 DOWNTO 4104 => '0') & (4103 DOWNTO 0 => '1'); 
    
    CONSTANT disp_data5 : STD_LOGIC_VECTOR(8191 DOWNTO 0) := (8191 DOWNTO 4105 => '1') & (4104 DOWNTO 4096 => '0') & (4095 DOWNTO 0 => '1');
    CONSTANT disp_data6 : STD_LOGIC_VECTOR(8191 DOWNTO 0) := (8191 DOWNTO 4689 => '1') & (4688 DOWNTO 4096 => '0') & (4095 DOWNTO 0 => '1');
    CONSTANT disp_data7 : STD_LOGIC_VECTOR(8191 DOWNTO 0) := (8191 DOWNTO 5121 => '1') & (5120 DOWNTO 4096 => '0') & (4095 DOWNTO 0 => '1');

    -- types
    TYPE state_type IS (SETUP, INIT, IDLE, DISPLAY_RDY, WRITE, CLEAR_DISPLAY,WRITE_CFG);
    SIGNAL state : state_type;
    
    

    CONSTANT init_seq : STD_LOGIC_VECTOR(207 DOWNTO 0) := x"AE00104081CFA1C8A6A83FD300D580D9F1DA12DB3020008D14AF";--"1010111000000000000100000100000010000001110011111010000111001000101001101010100000111111110100110000000011010101100000001101100111110001110110100001001011011011001100000010000000000010100011010001010010101111";
    
    CONSTANT disp_clear : STD_LOGIC_VECTOR(8191 DOWNTO 0) := (others=>'1');
    
    -- signals
    SIGNAL sclk_reg             : STD_LOGIC;
    SIGNAL sclk_counter         : UNSIGNED(5 DOWNTO 0);
    SIGNAL neg_tran_condition   : STD_LOGIC; -- Frequently used condition
    SIGNAL init_message         : STD_LOGIC_VECTOR(23 DOWNTO 0); -- TODO
    SIGNAL disp_message         : STD_LOGIC_VECTOR(8191 DOWNTO 0); -- TODO
    SIGNAL data_avail           : STD_LOGIC;
    signal next_disp            : STD_LOGIC;
   

BEGIN
    -- Concurrent Conditional Assignments
    OLED_SCLK                <= sclk_reg;
    neg_tran_condition  <= '1' WHEN (sclk_counter = SCLK_PERIOD - 1) AND (sclk_reg = '1') ELSE '0';
    
    -- SPI CLOCK GENERATOR 1 MHz
    sclk_gen : PROCESS (CLK100MHZ, CPU_RESETN)
    BEGIN
        IF CPU_RESETN = '0' THEN
            sclk_counter <= (OTHERS => '0');
            sclk_reg <= '0';
        ELSIF rising_edge(CLK100MHZ) THEN
            IF sclk_counter >= SCLK_PERIOD - 1 THEN
                sclk_counter <= (OTHERS => '0');
                sclk_reg <= NOT sclk_reg;
            ELSE
                sclk_counter <= sclk_counter + 1;
            END IF;
        END IF;
    END PROCESS;
    
    sample_btn : PROCESS(CLK100MHZ, CPU_RESETN, ACC_SAMPLE)
    BEGIN
        IF CPU_RESETN = '0' THEN
            data_avail <= '0';
        ELSIF rising_edge(CLK100MHZ) THEN
            data_avail <= ACC_SAMPLE;
            
            disp_message <= ACC_DATA;
        END IF;
    END PROCESS;

    state_machine : PROCESS (CLK100MHZ, CPU_RESETN)
        VARIABLE bit_init_counter : UNSIGNED(7 DOWNTO 0);
        VARIABLE bit_disp_counter : UNSIGNED(15 DOWNTO 0);
    BEGIN
        IF CPU_RESETN = '0' THEN
            bit_init_counter := FULL_INIT_LENGTH;
            bit_disp_counter := FULL_DISP_LENGTH;                                 -- we'll count down
        --    message     <= REG_WRITE_INST & POWER_CTRL_REG & POWER_CTRL_MODE;   -- we'll start with the configuration
            OLED_CSN    <= '1';
            OLED_SDA    <= '0';
            OLED_RES    <= '0'; 
            OLED_DC     <= '0';
            state       <= SETUP;
            next_disp <= '0';
        ELSIF rising_edge(CLK100MHZ) THEN
            CASE(state) IS
            
                WHEN SETUP =>
                   IF neg_tran_condition = '1' THEN
                     OLED_DC       <= '0';
                     OLED_CSN      <= '0';
                     OLED_RES      <= '1';
                     OLED_SDA    <= init_seq(to_integer(bit_init_counter));
                     state   <= INIT;
                   END IF;
                   
                WHEN INIT =>
                    OLED_SDA <= init_seq(to_integer(bit_init_counter));
                    IF neg_tran_condition = '1' THEN
                        -- check for transition first
                        IF bit_init_counter = 0 THEN                                                    -- "00000000" THEN
                         --   OLED_CSN      <= '1';
                            OLED_DC       <= '1';
                            state <= CLEAR_DISPLAY;
                        ELSE
                            bit_init_counter := bit_init_counter - 1;
                        END IF;
                    END IF;
                    
                WHEN CLEAR_DISPLAY =>
                  OLED_SDA <= disp_clear(to_integer(bit_disp_counter));
                       IF neg_tran_condition = '1' THEN
                        -- check for transition first
                          IF bit_disp_counter = 0 THEN                                -- "0000000000000" THEN
                            OLED_CSN      <= '1';
                         --   OLED_DC       <= '1';
                            bit_disp_counter := FULL_DISP_LENGTH;
                            state <= DISPLAY_RDY;
                          ELSE
                            bit_disp_counter := bit_disp_counter - 1;
                          END IF;  
                       END IF;
                    
                WHEN DISPLAY_RDY =>
                    IF data_avail = '1' THEN
                       state <= WRITE_CFG;
                    ELSE
                      state  <= DISPLAY_RDY;   
                    END IF;
                    
                WHEN WRITE_CFG =>
                    IF neg_tran_condition = '1' THEN
                        OLED_CSN <= '0';
                        OLED_SDA <= disp_message(to_integer(bit_disp_counter));
                        state    <= WRITE;
                    END IF;

                WHEN WRITE =>
                    OLED_SDA <= disp_message(to_integer(bit_disp_counter));
                    IF neg_tran_condition = '1' THEN
                            IF bit_disp_counter = 0 THEN                                -- "0000000000000" THEN
                              OLED_CSN      <= '1';
                              OLED_DC       <= '1';
                              bit_disp_counter := FULL_DISP_LENGTH;
                              state <= DISPLAY_RDY;
                            ELSE
                               bit_disp_counter := bit_disp_counter - 1;
                            END IF;
                    END IF;
                    
                WHEN OTHERS =>
                    state <= SETUP;
             END CASE;
        END IF;
    END PROCESS;
end serial_communication;

