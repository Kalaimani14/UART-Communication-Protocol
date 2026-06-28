`timescale 1ns / 1ps

// ============================================================
// STEP 1 — MODULE DECLARATION
// Transmitter converts 8-bit parallel data into
// a serial UART bitstream on the tx line
// ============================================================
module transmitter(
    input  wire       clk,       // System clock
    input  wire       rst,       // Synchronous reset
    input  wire       wr_enb,    // Write enable — tells TX to load new data
    input  wire       enb,       // Baud enable tick (from baud_rate module)
    input  wire [7:0] data_in,   // 8-bit data to transmit
    output reg        tx,        // Serial output line (UART TX)
    output wire       busy       // HIGH when transmitter is busy
);

// ============================================================
// STEP 2 — PARAMETER DECLARATION (State Encoding)
// 4 states needed so 2-bit encoding is used
// ============================================================
    parameter idle_state  = 2'b00;   // Waiting for data
    parameter start_state = 2'b01;   // Sending start bit (LOW)
    parameter data_state  = 2'b10;   // Sending 8 data bits one by one
    parameter stop_state  = 2'b11;   // Sending stop bit (HIGH)

// ============================================================
// STEP 3 — INTERNAL REGISTER DECLARATION
// ============================================================
    reg [7:0] data;             // Holds a copy of data_in for safe shifting
    reg [2:0] index;            // Tracks which bit (0–7) is being sent
    reg [1:0] state;           
                                // initialisation — use reset block instead

// ============================================================
// STEP 4 — INITIALIZATION / RESET BLOCK
// On rst=1 all registers go to safe known values
// tx line is held HIGH (UART idle line is always HIGH)

// ============================================================
    always @(posedge clk) begin
        if (rst) begin
            tx    <= 1'b1;          // UART idle line = HIGH
            state <= idle_state;
            index <= 3'h0;
            data  <= 8'h00;         
        end

// ============================================================
// STEP 5 — FSM LOGIC BLOCK
// Runs only when rst = 0
// Moves through 4 states to send one UART frame:
//   idle → start → data(x8) → stop → idle
// ============================================================
        else begin
            case (state)

// ------------------------------------------------------------
// STEP 5A — IDLE STATE
// Purpose  : Wait here until wr_enb goes HIGH
//            When wr_enb = 1, load data and move to start state
// tx line  : Stays HIGH (UART idle)
// ------------------------------------------------------------
                idle_state: begin
                    tx <= 1'b1;            
                                            // original did not drive tx here
                    if (wr_enb) begin
                        state <= start_state;
                        data  <= data_in;   // Latch data safely before transmitting
                        index <= 3'h0;
                    end
                    else
                        state <= idle_state;
                end

// ------------------------------------------------------------
// STEP 5B — START STATE
// Purpose  : Send the start bit = LOW for one baud period
//            Wait for enb tick then move to data state
// tx line  : Pulled LOW to signal frame start to receiver
// ------------------------------------------------------------
                start_state: begin
                    if (enb) begin
                        tx    <= 1'b0;      // Start bit is always LOW
                        state <= data_state;
                    end
                    else
                        state <= start_state;
                end

// ------------------------------------------------------------
// STEP 5C — DATA STATE
// Purpose  : Send 8 bits LSB first, one bit per enb tick
//            index tracks which bit is currently on tx line
//            After bit 7 is sent, move to stop state

// ------------------------------------------------------------
                data_state: begin
                    if (enb) begin
                        tx <= data[index];          // Put current bit on tx line
                        if (index == 3'h7) begin
                            state <= stop_state;    // All 8 bits sent
                            index <= 3'h0;         
                        end
                        else
                            index <= index + 3'h1;  // Move to next bit
                    end
                end

// ------------------------------------------------------------
// STEP 5D — STOP STATE
// Purpose  : Send the stop bit = HIGH for one baud period
//            After enb tick, return to idle
// tx line  : Pulled HIGH — marks end of UART frame
// ------------------------------------------------------------
                stop_state: begin
                    if (enb) begin
                        tx    <= 1'b1;      // Stop bit is always HIGH
                        state <= idle_state;
                    end
                end

// ------------------------------------------------------------
// STEP 5E — DEFAULT CASE
// Purpose  : Safety net for unknown states
//            Forces tx HIGH and returns to idle
// ------------------------------------------------------------
                default: begin
                    tx    <= 1'b1;
                    state <= idle_state;
                end

            endcase
        end
    end

// ============================================================
// STEP 6 — OUTPUT ASSIGN
// busy is HIGH whenever the FSM is NOT in idle
// External logic can check busy before writing new data
// ============================================================
    assign busy = (state != idle_state);    // No change — this was correct

// ============================================================
// STEP 7 — END MODULE
// ============================================================
endmodule