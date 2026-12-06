`timescale 1ns/1ps

module tb_REQ_ASYNC_RESET;
    // DUT signals
    logic       BITVAL;
    logic       Enable;
    logic       CLK;
    logic       RST;
    logic [6:0] CRC;
    
    // Clock period
    localparam CLK_PERIOD = 10;
    
    // DUT instantiation
    CRC_7 dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );
    
    // Clock generation
    initial begin
        CLK = 0;
        forever #(CLK_PERIOD/2) CLK = ~CLK;
    end
    
    // Task to apply reset and check
    task automatic check_reset(
        input logic rst_val,
        input logic enable_val,
        input logic bitval_val,
        input string scenario
    );
        // Apply stimulus
        RST = rst_val;
        Enable = enable_val;
        BITVAL = bitval_val;
        
        // Wait for a rising edge
        @(posedge CLK);
        #1; // Small delay to avoid race
        
        // Check reset takes priority
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: CRC = %07b, expected 0000000", scenario, CRC);
        end
        
        // Wait a few more cycles to ensure reset remains asserted
        repeat (2) @(posedge CLK);
        #1;
        
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s (after cycles): CRC = %07b, expected 0000000", scenario, CRC);
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 0;
        
        // Wait for initial clock edge
        @(posedge CLK);
        #1;
        
        // Scenario 1: reset_asserted - basic reset with no enable
        $display("Testing reset_asserted...");
        check_reset(1'b1, 1'b0, 1'b0, "reset_asserted");
        
        // Deassert reset and verify CRC remains 0
        RST = 0;
        @(posedge CLK);
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not cleared after reset deassertion: %07b", CRC);
        end
        
        // Scenario 2: reset_asserted_with_enable - reset with enable high
        $display("Testing reset_asserted_with_enable...");
        check_reset(1'b1, 1'b1, 1'b0, "reset_asserted_with_enable");
        
        // Deassert reset and verify CRC remains 0
        RST = 0;
        @(posedge CLK);
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not cleared after reset deassertion (with enable): %07b", CRC);
        end
        
        // Scenario 3: reset_asserted_with_bitval - reset with bitval high
        $display("Testing reset_asserted_with_bitval...");
        check_reset(1'b1, 1'b0, 1'b1, "reset_asserted_with_bitval");
        
        // Deassert reset and verify CRC remains 0
        RST = 0;
        @(posedge CLK);
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not cleared after reset deassertion (with bitval): %07b", CRC);
        end
        
        // Additional check: reset with both enable and bitval high
        $display("Testing reset_asserted_with_enable_and_bitval...");
        check_reset(1'b1, 1'b1, 1'b1, "reset_asserted_with_enable_and_bitval");
        
        // Deassert reset and verify CRC remains 0
        RST = 0;
        @(posedge CLK);
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not cleared after reset deassertion (with enable and bitval): %07b", CRC);
        end
        
        // Test asynchronous reset: assert reset between clock edges
        $display("Testing asynchronous reset assertion...");
        RST = 0;
        Enable = 1;
        BITVAL = 1;
        
        // Let CRC compute some value first
        repeat (3) @(posedge CLK);
        #1;
        
        // Assert reset asynchronously (between clock edges)
        #(CLK_PERIOD/4);
        RST = 1;
        #1;
        
        // Check CRC is immediately cleared
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Asynchronous reset not effective: CRC = %07b", CRC);
        end
        
        // Wait for next clock edge and verify still cleared
        @(posedge CLK);
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not cleared after async reset + clock edge: %07b", CRC);
        end
        
        // Deassert reset
        RST = 0;
        @(posedge CLK);
        #1;
        
        // Final check: after all resets, CRC should be 0
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Final CRC check failed: %07b", CRC);
        end
        
        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] Simulation timeout");
    end

endmodule
