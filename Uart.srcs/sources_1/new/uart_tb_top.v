`timescale 1ns / 1ps

// ============================================================
// STEP 1 — MODULE DECLARATION
// This is the TOP MODULE that connects all 3 submodules:
//   baud_rate   → generates timing ticks for TX and RX
//   transmitter → converts 8-bit data to serial bits on tx line
//   receiver    → reads serial bits and converts back to 8-bit data
//
// Think of this as the MAIN BOARD that plugs all chips together
// ============================================================
module uart_tb_top(
    input  wire       clk,          // System clock
    input  wire       rst,          // Synchronous reset
    input  wire [7:0] data_in,      // 8-bit data to transmit
    input  wire       wr_en,        // Write enable — start transmission
    input  wire       rdy_clr,      // Clear the ready flag after reading
    output wire       rdy,          // HIGH when receiver has a full byte
    output wire       busy,         // HIGH when transmitter is still sending
    output wire [7:0] data_out      // 8-bit received data output
);

// ============================================================
// STEP 2 — PARAMETER DECLARATION
// No parameters needed in top module
// Parameters live inside each submodule individually
// ============================================================
    // (none — all parameters are inside submodules)

// ============================================================
// STEP 3 — INTERNAL WIRE DECLARATION
// These wires carry signals between the submodules
// They are NOT visible outside this top module
// ============================================================
    wire tx_clk_en;     // Baud tick for transmitter  (1 pulse per bit period)
    wire rx_clk_en;     // Baud tick for receiver     (16 pulses per bit period)
    wire tx_wire;       // Serial line from transmitter output → receiver input
                        // FIXED: renamed from tx_temp to tx_wire for clarity

// ============================================================
// STEP 4 — SUBMODULE INSTANTIATION
// Each submodule is connected using named port mapping
// FIXED: Original used positional mapping — easy to get wrong
//        Named mapping (.port(signal)) is safer and clearer
// ============================================================

// ------------------------------------------------------------
// STEP 4A — BAUD RATE GENERATOR
// Purpose  : Generates two timing enable pulses
//            tx_clk_en → 1 pulse every 5208 clock cycles (9600 baud @ 50MHz)
//            rx_clk_en → 1 pulse every  325 clock cycles (16x oversample)
// FIXED    : Positional port map replaced with named port map
// ------------------------------------------------------------
    baud_rate brg (
        .clk    (clk),          // Input  : system clock
        .tx_enb (tx_clk_en),    // Output : TX baud enable tick
        .rx_enb (rx_clk_en)     // Output : RX baud enable tick (16x faster)
    );

// ------------------------------------------------------------
// STEP 4B — TRANSMITTER
// Purpose  : Takes 8-bit data_in and sends it bit by bit
//            on tx_wire using UART framing (start + data + stop)
// Inputs   : clk, rst, wr_en (load signal), tx_clk_en (baud tick), data_in
// Outputs  : tx_wire (serial line), busy (still transmitting flag)
// FIXED    : Positional port map replaced with named port map
// ------------------------------------------------------------
    transmitter ut (
        .clk     (clk),         // Input  : system clock
        .rst     (rst),         // Input  : reset
        .wr_enb  (wr_en),       // Input  : write enable to load data
        .enb     (tx_clk_en),   // Input  : baud rate tick from baud_rate
        .data_in (data_in),     // Input  : 8-bit parallel data
        .tx      (tx_wire),     // Output : serial UART bitstream
        .busy    (busy)         // Output : HIGH while transmitting
    );

// ------------------------------------------------------------
// STEP 4C — RECEIVER
// Purpose  : Reads tx_wire serial line bit by bit
//            Reconstructs the original 8-bit byte in data_out
//            Asserts rdy when full byte is received
// Inputs   : clk, rst, tx_wire (serial in), rdy_clr, rx_clk_en
// Outputs  : rdy (byte ready flag), data_out (8-bit parallel data)
// FIXED    : Positional port map replaced with named port map
// ------------------------------------------------------------
    receiver ur (
        .clk      (clk),        // Input  : system clock
        .rst      (rst),        // Input  : reset
        .rx       (tx_wire),    // Input  : serial line from transmitter
        .rdy_clr  (rdy_clr),    // Input  : clears rdy flag after CPU reads
        .clk_en   (rx_clk_en),  // Input  : 16x baud tick from baud_rate
        .rdy      (rdy),        // Output : HIGH when full byte is ready
        .data_out (data_out)    // Output : 8-bit received parallel data
    );

// ============================================================
// STEP 5 — END MODULE
// ============================================================
endmodule