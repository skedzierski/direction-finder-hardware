# ----------------------------------------------------------------------------
#     _____
#    /     \
#   /____   \____
#  / \===\   \==/
# /___\===\___\/  AVNET Design Resource Center
#      \======/         www.em.avnet.com/drc
#       \====/
# ----------------------------------------------------------------------------
#
#  Created With Avnet UCF Generator V0.4.0
#     Date: Saturday, June 30, 2012
#     Time: 12:18:55 AM
#
#  This design is the property of Avnet.  Publication of this
#  design is not authorized without written consent from Avnet.
#
#  Please direct any questions to:
#     ZedBoard.org Community Forums
#     http://www.zedboard.org
#
#  Disclaimer:
#     Avnet, Inc. makes no warranty for the use of this code or design.
#     This code is provided  "As Is". Avnet, Inc assumes no responsibility for
#     any errors, which may appear in this code, nor does it make a commitment
#     to update the information contained herein. Avnet, Inc specifically
#     disclaims any implied warranties of fitness for a particular purpose.
#                      Copyright(c) 2012 Avnet, Inc.
#                              All rights reserved.
#
# ----------------------------------------------------------------------------
#
#  Notes:
#
#  10 August 2012
#     IO standards based upon Bank 34 and Bank 35 Vcco supply options of 1.8V,
#     2.5V, or 3.3V are possible based upon the Vadj jumper (J18) settings.
#     By default, Vadj is expected to be set to 1.8V but if a different
#     voltage is used for a particular design, then the corresponding IO
#     standard within this UCF should also be updated to reflect the actual
#     Vadj jumper selection.
#
#  09 September 2012
#     Net names are not allowed to contain hyphen characters '-' since this
#     is not a legal VHDL87 or Verilog character within an identifier.
#     HDL net names are adjusted to contain no hyphen characters '-' but
#     rather use underscore '_' characters.  Comment net name with the hyphen
#     characters will remain in place since these are intended to match the
#     schematic net names in order to better enable schematic search.
#
#  17 April 2014
#     Pin constraint for toggle switch SW7 was corrected to M15 location.
#
#  16 April 2015
#     Corrected the way that entire banks are assigned to a particular IO
#     standard so that it works with more recent versions of Vivado Design
#     Suite and moved the IO standard constraints to the end of the file
#     along with some better organization and notes like we do with our SOMs.
#
#   6 June 2016
#     Corrected error in signal name for package pin N19 (FMC Expansion Connector)
#
#
# ----------------------------------------------------------------------------

# ----------------------------------------------------------------------------
# Clock Source - Bank 13
# ----------------------------------------------------------------------------
set_property PACKAGE_PIN Y9 [get_ports {clk}];  # "GCLK"


# ----------------------------------------------------------------------------
# JB Pmod - Bank 13
# ----------------------------------------------------------------------------
set_property PACKAGE_PIN W12 [get_ports {txd}];  # "JB1"
set_property PACKAGE_PIN W11 [get_ports {rxd}];  # "JB2"

# ----------------------------------------------------------------------------
# User LEDs - Bank 33
# ----------------------------------------------------------------------------
set_property PACKAGE_PIN T22 [get_ports led_out_0]
set_property PACKAGE_PIN T21 [get_ports led1]
set_property PACKAGE_PIN U22 [get_ports {led2}];  # "LD2"
set_property PACKAGE_PIN U21 [get_ports t_valid]
set_property PACKAGE_PIN V22 [get_ports t_ready]
set_property PACKAGE_PIN W22 [get_ports t_fifo_ready]
set_property PACKAGE_PIN U19 [get_ports LED_SUSPEND]
set_property PACKAGE_PIN U14 [get_ports LED_OUT]

# ----------------------------------------------------------------------------
# User Push Buttons - Bank 34
# ----------------------------------------------------------------------------
set_property PACKAGE_PIN P16 [get_ports {btnC}];  # "BTNC"
set_property PACKAGE_PIN R16 [get_ports {btnD}];  # "BTND"
set_property PACKAGE_PIN N15 [get_ports {btnL}];  # "BTNL"
set_property PACKAGE_PIN R18 [get_ports {btnR}];  # "BTNR"
set_property PACKAGE_PIN T18 [get_ports {btnU}];  # "BTNU"

## ----------------------------------------------------------------------------
## User DIP Switches - Bank 35
## ----------------------------------------------------------------------------
set_property PACKAGE_PIN F22 [get_ports {sw0}];  # "SW0"
set_property PACKAGE_PIN G22 [get_ports {sw1}];  # "SW1"
set_property PACKAGE_PIN H22 [get_ports {sw2}];  # "SW2"
set_property PACKAGE_PIN F21 [get_ports {sw3}];  # "SW3"
set_property PACKAGE_PIN H19 [get_ports {sw4}];  # "SW4"
#set_property PACKAGE_PIN H18 [get_ports {sw5}];  # "SW5"
#set_property PACKAGE_PIN H17 [get_ports {sw6}];  # "SW6"
#set_property PACKAGE_PIN M15 [get_ports {sw7}];  # "SW7"

## ----------------------------------------------------------------------------
## FMC Expansion Connector - Bank 34
## ----------------------------------------------------------------------------
set_property PACKAGE_PIN L19 [get_ports {FMC_CLK0_N}];  # "FMC-CLK0_N"
set_property PACKAGE_PIN L18 [get_ports {FMC_CLK0_P}];  # "FMC-CLK0_P"
set_property PACKAGE_PIN M20 [get_ports ft600_rd_n]
set_property PACKAGE_PIN M19 [get_ports ft600_oe_n]
set_property PACKAGE_PIN N20 [get_ports {FMC_LA01_CC_N}];  # "FMC-LA01_CC_N"
set_property PACKAGE_PIN N19 [get_ports {FMC_LA01_CC_P}];  # "FMC-LA01_CC_P" - corrected 6/6/16 GE
set_property PACKAGE_PIN P18 [get_ports {FMC_LA02_N}];  # "FMC-LA02_N"
set_property PACKAGE_PIN P17 [get_ports {FMC_LA02_P}];  # "FMC-LA02_P"
set_property PACKAGE_PIN P22 [get_ports {FMC_LA03_N}];  # "FMC-LA03_N"
set_property PACKAGE_PIN N22 [get_ports {FMC_LA03_P}];  # "FMC-LA03_P"
set_property PACKAGE_PIN M22 [get_ports {FMC_LA04_N}];  # "FMC-LA04_N"
set_property PACKAGE_PIN M21 [get_ports {FMC_LA04_P}];  # "FMC-LA04_P"
set_property PACKAGE_PIN K18 [get_ports {FMC_LA05_N}];  # "FMC-LA05_N"
set_property PACKAGE_PIN J18 [get_ports {FMC_LA05_P}];  # "FMC-LA05_P"
set_property PACKAGE_PIN L22 [get_ports {FMC_LA06_N}];  # "FMC-LA06_N"
set_property PACKAGE_PIN L21 [get_ports {FMC_LA06_P}];  # "FMC-LA06_P"
set_property PACKAGE_PIN T17 [get_ports ft600_txe_n]
set_property PACKAGE_PIN T16 [get_ports ft600_rxf_n]
set_property PACKAGE_PIN J22 [get_ports ft600_siwu_n]
set_property PACKAGE_PIN J21 [get_ports ft600_wr_n]
set_property PACKAGE_PIN R21 [get_ports {ft600_be[2]}]
set_property PACKAGE_PIN R20 [get_ports {ft600_be[3]}]
set_property PACKAGE_PIN T19 [get_ports ft600_reset_n]
set_property PACKAGE_PIN R19 [get_ports ft600_wakeup_n]
set_property PACKAGE_PIN N18 [get_ports {FMC_LA11_N}];  # "FMC-LA11_N"
set_property PACKAGE_PIN N17 [get_ports {FMC_LA11_P}];  # "FMC-LA11_P"
set_property PACKAGE_PIN P21 [get_ports {FMC_LA12_N}];  # "FMC-LA12_N"
set_property PACKAGE_PIN P20 [get_ports {FMC_LA12_P}];  # "FMC-LA12_P"
set_property PACKAGE_PIN M17 [get_ports {FMC_LA13_N}];  # "FMC-LA13_N"
set_property PACKAGE_PIN L17 [get_ports {FMC_LA13_P}];  # "FMC-LA13_P"
set_property PACKAGE_PIN K20 [get_ports ft600_gpio1]
set_property PACKAGE_PIN K19 [get_ports ft600_gpio0]
set_property PACKAGE_PIN J17 [get_ports {ft600_be_n[0]}];  # "FMC-LA15_N"
set_property PACKAGE_PIN J16 [get_ports {ft600_be_n[1]}];  # "FMC-LA15_P"
set_property PACKAGE_PIN K21 [get_ports {FMC_LA16_N}];  # "FMC-LA16_N"
set_property PACKAGE_PIN J20 [get_ports {FMC_LA16_P}];  # "FMC-LA16_P"

## ----------------------------------------------------------------------------
## FMC Expansion Connector - Bank 35
## ----------------------------------------------------------------------------
set_property PACKAGE_PIN C19 [get_ports {FMC_CLK1_N}];  # "FMC-CLK1_N"
set_property PACKAGE_PIN D18 [get_ports {FMC_CLK1_P}];  # "FMC-CLK1_P"
set_property PACKAGE_PIN B20 [get_ports {ft600_data[30]}]
set_property PACKAGE_PIN B19 [get_ports {ft600_data[31]}]
set_property PACKAGE_PIN C20 [get_ports {FMC_LA18_CC_N}];  # "FMC-LA18_CC_N"

set_property PACKAGE_PIN D20 [get_ports ft600_clk]

# Spróbować zakomentować ten constraint
#set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets -of [get_ports ft600_clk]]

create_clock -period 15.150 -name ftdi_clk -waveform {0.000 7.575} [get_ports ft600_clk]
#set_input_delay -clock [get_clocks ftdi_clk] 2.0 [get_ports {{ft600_data[0]} {ft600_data[1]} {ft600_data[2]} {ft600_data[3]} {ft600_data[4]} {ft600_data[5]} {ft600_data[6]} {ft600_data[7]} {ft600_data[8]} {ft600_data[9]} {ft600_data[10]} {ft600_data[11]} {ft600_data[12]} {ft600_data[13]} {ft600_data[14]} {ft600_data[15]} {ft600_data[16]} {ft600_data[17]} {ft600_data[18]} {ft600_data[19]} {ft600_data[20]} {ft600_data[21]} {ft600_data[22]} {ft600_data[23]} {ft600_data[24]} {ft600_data[25]} {ft600_data[26]} {ft600_data[27]} {ft600_data[28]} {ft600_data[29]} {ft600_data[30]} {ft600_data[31]} ft600_rxf_n}]
# Pozwiększyć output delay 2ns
set_input_delay -clock [get_clocks ftdi_clk] -max 13.000 [get_ports {{ft600_data[*]} ft600_rxf_n}]
set_input_delay -clock [get_clocks ftdi_clk] -min 4.000 [get_ports {{ft600_data[*]} ft600_rxf_n}]
set_output_delay -clock [get_clocks ftdi_clk] -max 7.000 [get_ports {ft600_oe_n ft600_rd_n ft600_wr_n}]
#set_output_delay -clock [get_clocks ftdi_clk] 7.0 [get_ports {ft600_oe_n ft600_rd_n ft600_wr_n}];
#set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets -of [get_pins ft600_clk_IBUF_inst/O]]


set_property PACKAGE_PIN G16 [get_ports {ft600_data[26]}]
set_property PACKAGE_PIN G15 [get_ports {ft600_data[27]}]
set_property PACKAGE_PIN G21 [get_ports {ft600_data[28]}]
set_property PACKAGE_PIN G20 [get_ports {ft600_data[29]}]
set_property PACKAGE_PIN E20 [get_ports {ft600_data[20]}]
set_property PACKAGE_PIN E19 [get_ports {ft600_data[22]}]
set_property PACKAGE_PIN F19 [get_ports {ft600_data[21]}]
set_property PACKAGE_PIN G19 [get_ports {ft600_data[23]}]
set_property PACKAGE_PIN D15 [get_ports {ft600_data[24]}]
set_property PACKAGE_PIN E15 [get_ports {ft600_data[25]}]
set_property PACKAGE_PIN A19 [get_ports {ft600_data[12]}]
set_property PACKAGE_PIN A18 [get_ports {ft600_data[14]}]
set_property PACKAGE_PIN C22 [get_ports {ft600_data[13]}]
set_property PACKAGE_PIN D22 [get_ports {ft600_data[15]}]
set_property PACKAGE_PIN E18 [get_ports {ft600_data[17]}]
set_property PACKAGE_PIN F18 [get_ports {ft600_data[19]}]
set_property PACKAGE_PIN D21 [get_ports {ft600_data[16]}]
set_property PACKAGE_PIN E21 [get_ports {ft600_data[18]}]
set_property PACKAGE_PIN A17 [get_ports {ft600_data[8]}]
set_property PACKAGE_PIN A16 [get_ports {ft600_data[10]}]
set_property PACKAGE_PIN C18 [get_ports {ft600_data[9]}]
set_property PACKAGE_PIN C17 [get_ports {ft600_data[11]}]
set_property PACKAGE_PIN B15 [get_ports {ft600_data[4]}]
set_property PACKAGE_PIN C15 [get_ports {ft600_data[6]}]
set_property PACKAGE_PIN B17 [get_ports {ft600_data[5]}]
set_property PACKAGE_PIN B16 [get_ports {ft600_data[7]}]
set_property PACKAGE_PIN A22 [get_ports {ft600_data[0]}]
set_property PACKAGE_PIN A21 [get_ports {ft600_data[2]}]
set_property PACKAGE_PIN B22 [get_ports {ft600_data[1]}]
set_property PACKAGE_PIN B21 [get_ports {ft600_data[3]}]

set_property PULLTYPE PULLUP [get_ports ft600_wakeup_n]
set_property PULLTYPE PULLUP [get_ports ft600_reset_n]
set_property PULLTYPE PULLUP [get_ports ft600_siwu_n]



# ----------------------------------------------------------------------------
# IOSTANDARD Constraints
#
# Note that these IOSTANDARD constraints are applied to all IOs currently
# assigned within an I/O bank.  If these IOSTANDARD constraints are
# evaluated prior to other PACKAGE_PIN constraints being applied, then
# the IOSTANDARD specified will likely not be applied properly to those
# pins.  Therefore, bank wide IOSTANDARD constraints should be placed
# within the XDC file in a location that is evaluated AFTER all
# PACKAGE_PIN constraints within the target bank have been evaluated.
#
# Un-comment one or more of the following IOSTANDARD constraints according to
# the bank pin assignments that are required within a design.
# ----------------------------------------------------------------------------

# Note that the bank voltage for IO Bank 33 is fixed to 3.3V on ZedBoard.
set_property IOSTANDARD LVCMOS33 [get_ports -of_objects [get_iobanks 33]]

# Set the bank voltage for IO Bank 34 to 1.8V by default.
# set_property IOSTANDARD LVCMOS33 [get_ports -of_objects [get_iobanks 34]];
# set_property IOSTANDARD LVCMOS25 [get_ports -of_objects [get_iobanks 34]];
set_property IOSTANDARD LVCMOS18 [get_ports -of_objects [get_iobanks 34]]

# Set the bank voltage for IO Bank 35 to 1.8V by default.
# set_property IOSTANDARD LVCMOS33 [get_ports -of_objects [get_iobanks 35]];
# set_property IOSTANDARD LVCMOS25 [get_ports -of_objects [get_iobanks 35]];
set_property IOSTANDARD LVCMOS18 [get_ports -of_objects [get_iobanks 35]]

# Note that the bank voltage for IO Bank 13 is fixed to 3.3V on ZedBoard.
set_property IOSTANDARD LVCMOS33 [get_ports -of_objects [get_iobanks 13]];