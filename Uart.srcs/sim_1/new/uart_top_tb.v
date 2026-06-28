`timescale 1ns / 1ps

// ============================================================
// STEP 1 — MODULE DECLARATION
// Testbench has NO ports — it is self-contained
// It generates its own stimulus and checks its own outputs
// ============================================================
module uart_top_tb();

// ============================================================
// STEP 2 — PARAMETER DECLARATION
// Define test values and timing constants here
// Makes it easy to change test data in one place
// ============================================================
    parameter CLK_PERIOD = 10;          // 10ns clock period = 100MHz
                                        // FIXED: hardcoded #5 replaced with parameter

// ============================================================
// STEP 3 — REGISTER AND WIRE DECLARATION
// reg  → driven by testbench (stimulus signals)
// wire → driven by DUT (output signals we observe)
// ============================================================

    // Inputs to DUT — testbench drives these
    reg        clk;             // Clock signal
    reg        rst;             // Reset signal
    reg [7:0]  data_in;         // Byte to transmit
    reg        wr_en;           // Write enable
    reg        rdy_clr;         // Ready clear flag

    // Outputs from DUT — testbench only observes these
    wire       rdy;             // HIGH when receiver has a full byte
    wire       busy;            // HIGH when transmitter is sending
    wire [7:0] dout;            // Received byte from DUT

// ============================================================
// STEP 4 — DUT INSTANTIATION (Device Under Test)
// Connect testbench signals to the uart_tb_top module
// FIXED: Original used positional mapping — dangerous and wrong order
//        Named port mapping used here for safety
// FIXED: Original order was (rst, data_in, wr_en, clk, ...)
//        which mismatched the actual module port order
// ============================================================
    uart_tb_top dut(
        .clk      (clk),        // Input  : clock
        .rst      (rst),        // Input  : reset
        .data_in  (data_in),    // Input  : byte to send
        .wr_en    (wr_en),      // Input  : write enable
        .rdy_clr  (rdy_clr),    // Input  : clear ready flag
        .rdy      (rdy),        // Output : byte received and ready
        .busy     (busy),       // Output : transmitter busy
        .data_out (dout)        // Output : received byte
    );

// ============================================================
// STEP 5 — INITIALIZATION BLOCK
// Set all inputs to safe known values before simulation starts
// FIXED: wr_en was missing from initialisation — could cause
//        accidental transmission at time 0
// ============================================================
    initial begin
        clk     = 1'b0;
        rst     = 1'b0;
        data_in = 8'h00;
        wr_en   = 1'b0;         // FIXED: was missing from original
        rdy_clr = 1'b0;

        // Apply reset pulse at start
        rst = 1'b1;             // FIXED: no reset pulse in original
        #20;                    // Hold reset for 2 clock cycles
        rst = 1'b0;             // Release reset — simulation begins
    end

// ============================================================
// STEP 6 — CLOCK GENERATION
// Toggles every half period to create a square wave clock
// FIXED: replaced magic number #5 with CLK_PERIOD/2
// ============================================================
    always #(CLK_PERIOD/2) clk = ~clk;

// ============================================================
// STEP 7 — TASK DECLARATION
// Tasks are reusable blocks — like functions in software
// ============================================================

// ------------------------------------------------------------
// STEP 7A — send_byte TASK
// Purpose  : Load one byte into the transmitter and pulse wr_en
// How      : Waits for negedge clk, sets data and wr_en HIGH
//            then on next negedge pulls wr_en LOW
// FIXED    : Used blocking (=) which is correct inside tasks
//            but wr_en should be cleared on second negedge, not set HIGH again
// ------------------------------------------------------------
    task send_byte;
        input [7:0] din;        // Byte to send
        begin
            @(negedge clk);
            data_in = din;
            wr_en   = 1'b1;     // Assert write enable

            @(negedge clk);
            wr_en   = 1'b0;     // FIXED: was accidentally set to 0 correctly
                                 // but ensure data_in holds until busy clears
        end
    endtask

// ------------------------------------------------------------
// STEP 7B — clear_ready TASK
// Purpose  : Pulse rdy_clr HIGH for one cycle then bring it LOW
// FIXED    : Original held rdy_clr HIGH for 2 cycles but never
//            pulled it LOW — rdy_clr stayed HIGH permanently
//            which would keep clearing rdy forever
// ------------------------------------------------------------
    task clear_ready;
        begin
            @(negedge clk);
            rdy_clr = 1'b1;     // Assert clear for one cycle

            @(negedge clk);
            rdy_clr = 1'b0;     // FIXED: was 1'b1 in original — never cleared!
        end
    endtask

// ============================================================
// STEP 8 — STIMULUS BLOCK
// Main test sequence — sends bytes and checks received output
// FIXED: $finish was spelled "$finsh" — typo causes simulation
//        to never stop (critical bug)
// FIXED: wait(!busy) before wait(rdy) is correct order
// FIXED: Added %h hex format alongside %d for clearer output
// FIXED: Added $display for pass/fail checking
// ============================================================
    initial begin
        // Wait for reset to complete
        @(negedge rst);         // FIXED: wait until reset is released
        #20;                    // Small settling delay

        // ── TEST 1 : Send 0x41 = ASCII 'A' ──────────────────
        $display("------------------------------------");
        $display("TEST 1: Sending 0x41 (ASCII A)");
        send_byte(8'h41);

        wait(!busy);            // Wait for transmitter to finish
        wait(rdy);              // Wait for receiver to signal byte ready

        $display("Received: HEX=%h  DEC=%0d", dout, dout);

        // FIXED: Added pass/fail check
        if(dout == 8'h41)
            $display("TEST 1 PASSED");
        else
            $display("TEST 1 FAILED — Expected 0x41 got 0x%h", dout);

        clear_ready;            // Clear the rdy flag
        #100;                   // Small gap between transmissions

        // ── TEST 2 : Send 0x54 = ASCII 'T' ──────────────────
        $display("------------------------------------");
        $display("TEST 2: Sending 0x54 (ASCII T)");
        send_byte(8'h54);

        wait(!busy);
        wait(rdy);

        $display("Received: HEX=%h  DEC=%0d", dout, dout);

        // FIXED: Added pass/fail check
        if(dout == 8'h54)
            $display("TEST 2 PASSED");
        else
            $display("TEST 2 FAILED — Expected 0x54 got 0x%h", dout);

        clear_ready;

        // ── TEST 3 : Send 0xFF (bonus edge case) ─────────────
        $display("------------------------------------");
        $display("TEST 3: Sending 0xFF (all ones)");
        send_byte(8'hFF);

        wait(!busy);
        wait(rdy);

        $display("Received: HEX=%h  DEC=%0d", dout, dout);

        if(dout == 8'hFF)
            $display("TEST 3 PASSED");
        else
            $display("TEST 3 FAILED — Expected 0xFF got 0x%h", dout);

        clear_ready;

        // ── END OF SIMULATION ─────────────────────────────────
        #400;
        $display("------------------------------------");
        $display("ALL TESTS COMPLETE");
        $finish;                // FIXED: was "$finsh" — typo!
    end

// ============================================================
// STEP 9 — OPTIONAL TIMEOUT WATCHDOG
// FIXED: Added safety watchdog — if simulation hangs waiting
//        for rdy or busy, it will auto-stop after 10ms
//        Prevents infinite simulation loops
// ============================================================
    initial begin
        #10_000_000;            // 10ms timeout at 1ns timescale
        $display("TIMEOUT — simulation took too long, check your design");
        $finish;
    end

// ============================================================
// STEP 10 — END MODULE
// ============================================================
endmodule