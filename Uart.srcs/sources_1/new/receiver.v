`timescale 1ns / 1ps

// ============================================================
// STEP 1 — MODULE DECLARATION
// STEP 2 — PARAMETER DECLARATION (State Encoding)
// STEP 3 — INTERNAL REGISTER DECLARATION
// STEP 4 — INITIALIZATION / RESET BLOCK
// STEP 5 — FSM LOGIC BLOCK
    // STEP 5A — START STATE
    // STEP 5B — DATA SAMPLING STATE
    // STEP 5C — STOP STATE
    // STEP 5D — DEFAULT CASE
// STEP 6 — END MODULE
// ============================================================

// ============================================================
// STEP 1 — MODULE DECLARATION
// Define the module name and all input/output ports
// ============================================================
module receiver(
    input  wire       clk,        // System clock
    input  wire       rst,        // Synchronous reset
    input  wire       rx,         // Serial data input (UART RX line)
    input  wire       rdy_clr,    // Clears the ready flag from outside
    input  wire       clk_en,     // Clock enable (baud rate tick)
    output reg        rdy,        // High when a full byte is received
    output reg [7:0]  data_out    // 8-bit received data output
);

// ============================================================
// STEP 2 — PARAMETER DECLARATION (State Encoding)
// Name each FSM state with a 2-bit value
// ============================================================
    parameter start_state    = 2'b00;   // Waiting for start bit
    parameter data_out_state = 2'b01;   // Sampling 8 data bits
    parameter stop_state     = 2'b10;   // Verifying stop bit

// ============================================================
// STEP 3 — INTERNAL REGISTER DECLARATION
// All internal signals used inside the FSM
// ============================================================
    reg [1:0] state;            // Holds current FSM state       
    reg [3:0] index;            // Tracks which bit (0–7) we are sampling
    reg [3:0] sample;           // Counts clock ticks within one bit period (0–15)
    reg [7:0] temp_register;    // Temporarily holds received bits before latching

// ============================================================
// STEP 4 — INITIALIZATION / RESET BLOCK
// On rst=1, all registers are cleared to safe default values
// rdy_clr is also handled here to deassert the ready flag
// ============================================================
    always @(posedge clk) begin
        if (rst) begin
            rdy           <= 1'b0;          // Clear ready flag
            data_out      <= 8'h00;         // Clear output data
            state         <= start_state;   // Go back to start state  
            sample        <= 4'd0;          // Reset sample counter
            index         <= 4'd0;          // Reset bit index
            temp_register <= 8'h00;         // Clear shift register
        end
        else if (rdy_clr) begin
            rdy <= 1'b0;                    // External clear of ready flag 
        end
    end

// ============================================================
// STEP 5 — FSM LOGIC BLOCK
// Runs only when clk_en=1 (baud rate tick) and rst=0
// Three states: start → data → stop → start
// ============================================================
    always @(posedge clk) begin
        if (!rst && clk_en) begin

            case (state)    

// ------------------------------------------------------------
// STEP 5A — START STATE
// Purpose : Detect the falling edge of rx (start bit)
//           Count to mid-point of start bit (sample == 7)
//           Then move to data sampling state
// ------------------------------------------------------------
                start_state: begin
                    if (rx == 1'b0)                 // Start bit detected (rx goes LOW)
                        sample <= sample + 1'b1;    // Keep counting
                    else
                        sample <= 4'd0;             // Glitch/noise — reset counter

                    if (sample == 4'd7) begin       // Mid-point of start bit reached
                        state         <= data_out_state;  
                        sample        <= 4'd0;
                        index         <= 4'd0;
                        temp_register <= 8'h00;           
                    end
                end

// ------------------------------------------------------------
// STEP 5B — DATA SAMPLING STATE
// Purpose : Sample rx at the centre of each bit (sample == 8)
//           Store each bit into temp_register[index]
//           After 8 bits are received, move to stop state
// ------------------------------------------------------------
                data_out_state: begin
                    sample <= sample + 1'b1;        // Count every tick

                    if (sample == 4'h8) begin       // Mid-point of each data bit
                        temp_register[index] <= rx; // Capture the bit
                        index <= index + 1'b1;      // Move to next bit position
                    end

                    if (index == 4'd8 && sample == 4'd15)   // All 8 bits done
                        state <= stop_state;
                end

// ------------------------------------------------------------
// STEP 5C — STOP STATE
// Purpose : Wait through the stop bit period (sample == 15)
//           Latch temp_register into data_out
//           Assert rdy = 1 to signal byte is ready
//           Return to start state for next byte
// ------------------------------------------------------------
                stop_state: begin
                    if (sample == 4'd15) begin      // End of stop bit
                        state    <= start_state;    // Ready for next byte
                        data_out <= temp_register;  // Latch received byte
                        rdy      <= 1'b1;           // Signal byte is ready
                        sample   <= 4'd0;           // Reset counter
                    end
                    else begin
                        sample <= sample + 1'b1;   
                    end
                end

// ------------------------------------------------------------
// STEP 5D — DEFAULT CASE
// Purpose : Safety net — if state is unknown, reset to start
// ------------------------------------------------------------
                default: state <= start_state;

            endcase
        end
    end

// ============================================================
// STEP 6 — END MODULE
// ============================================================
endmodule