`timescale 1ns / 1ps

// ============================================================
// STEP 1 — MODULE DECLARATION
// Define module name and all input/output ports
// tx_enb : Enable pulse for transmitter (once every 5208 ticks)
// rx_enb : Enable pulse for receiver   (once every 325 ticks)
//          rx runs 16x faster than tx for mid-bit sampling
// ============================================================
module baud_rate(
    input  wire clk,        // System clock (assumed 100 MHz)
    output wire tx_enb,     
    output wire rx_enb     
);

// ============================================================
// STEP 2 — PARAMETER DECLARATION
// Baud rate divider values for 9600 baud at 100 MHz clock
//   TX divider : 100_000_000 / 9600        = 10416 ticks → compare at 10415
//   RX divider : 100_000_000 / (9600 x 16) =   651 ticks → compare at 650
//
// YOUR ORIGINAL VALUES (5208 / 325) match 50 MHz clock:
//   50_000_000 / 9600        = 5208
//   50_000_000 / (9600 x 16) =  326  ← should be 325 (0 to 325 = 326 steps)
// Keep your values if your clock is 50 MHz — just change parameters below
// ============================================================
    parameter TX_MAX = 13'd5207;    // Count 0→5207 = 5208 ticks 
    parameter RX_MAX = 10'd324;     // Count 0→324  =  325 ticks 

// ============================================================
// STEP 3 — INTERNAL REGISTER DECLARATION
// Counters that free-run and reset at their terminal count
// ============================================================
    reg [12:0] tx_counter;      // 13-bit counter for TX baud tick  (0 to 5207)
    reg [9:0]  rx_counter;      // 10-bit counter for RX baud tick  (0 to 324)

// ============================================================
// STEP 4 — INITIALIZATION / RESET
//        If your design has no rst, initialize regs to 0 in declaration
// ============================================================

// ============================================================
// STEP 5A — TX COUNTER BLOCK
// Counts from 0 to TX_MAX, then resets to 0
// Generates one tx_enb pulse every 5208 clock cycles

// ============================================================
    always @(posedge clk) begin
        if (tx_counter == TX_MAX)
            tx_counter <= 13'd0;        
        else
            tx_counter <= tx_counter + 1'b1;
    end

// ============================================================
// STEP 5B — RX COUNTER BLOCK
// Counts from 0 to RX_MAX, then resets to 0
// Generates one rx_enb pulse every 325 clock cycles
// Runs 16x faster than TX so receiver can sample mid-bit

// ============================================================
    always @(posedge clk) begin
        if (rx_counter == RX_MAX)
            rx_counter <= 10'd0;       
        else
            rx_counter <= rx_counter + 1'b1;
    end

// ============================================================
// STEP 6 — OUTPUT ASSIGN (Enable Pulse Generation)

//   assign tx_enb = (tx_counter) ? 1 : 0
//   This means tx_enb is HIGH for 5207 cycles and LOW for only 1 cycle
//   That is NOT a baud enable pulse — it is almost always HIGH
//
// CORRECT logic:
//   tx_enb should be HIGH for exactly ONE clock cycle at terminal count
//   rx_enb should be HIGH for exactly ONE clock cycle at terminal count
// ============================================================
    assign tx_enb = (tx_counter == TX_MAX) ? 1'b1 : 1'b0;   // 1-cycle pulse at top
    assign rx_enb = (rx_counter == RX_MAX) ? 1'b1 : 1'b0;   // 1-cycle pulse at top

// ============================================================
// STEP 7 — END MODULE
// ============================================================
endmodule