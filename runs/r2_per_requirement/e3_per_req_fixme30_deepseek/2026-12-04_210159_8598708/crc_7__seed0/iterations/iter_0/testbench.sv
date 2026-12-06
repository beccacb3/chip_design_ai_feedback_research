`timescale 1ns/1ps

module tb_REQ_ASYNC_RESET;
    // DUT signals
    logic       BITVAL;
    logic       Enable;
    logic       CLK;
    logic       RST;
    logic [6:0] CRC;
    
    // Clock generation
    initial begin
        CLK = 0;
        forever #5 CLK = ~CLK;
    end
    
    // DUT instantiation
    CRC_7 dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );
    
    // Task to apply reset and check
    task automatic check_reset(input string scenario);
        // Apply reset
        RST = 1;
        // Wait for a few clock edges to ensure reset is active
        @(posedge CLK);
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: CRC not cleared to 0 after reset, got %07b", scenario, CRC);
        end
        // Deassert reset
        RST = 0;
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 0;
        
        // Wait for initial stabilization
        #10;
        
        // Scenario 1: reset_asserted - basic reset check
        begin
            // First, load some non-zero state
            Enable = 1;
            BITVAL = 1;
            @(posedge CLK);
            #1;
            // Verify we have non-zero state
            if (CRC === 7'b0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted: Failed to load non-zero state before reset test");
            end
            // Now apply reset
            check_reset("reset_asserted");
        end
        
        // Scenario 2: reset_asserted_with_enable - reset while enable is high
        begin
            // Load some state
            Enable = 1;
            BITVAL = 1;
            @(posedge CLK);
            #1;
            // Apply reset while enable is high
            RST = 1;
            Enable = 1;
            @(posedge CLK);
            #1;
            if (CRC !== 7'b0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted_with_enable: CRC not cleared to 0 with enable high, got %07b", CRC);
            end
            RST = 0;
            Enable = 0;
        end
        
        // Scenario 3: reset_asserted_with_bitval - reset while bitval is high
        begin
            // Load some state
            Enable = 1;
            BITVAL = 1;
            @(posedge CLK);
            #1;
            // Apply reset while bitval is high
            RST = 1;
            BITVAL = 1;
            @(posedge CLK);
            #1;
            if (CRC !== 7'b0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted_with_bitval: CRC not cleared to 0 with bitval high, got %07b", CRC);
            end
            RST = 0;
            BITVAL = 0;
        end
        
        // Additional check: reset priority over enable and bitval simultaneously
        begin
            // Load some state
            Enable = 1;
            BITVAL = 1;
            @(posedge CLK);
            #1;
            // Apply reset with both enable and bitval high
            RST = 1;
            Enable = 1;
            BITVAL = 1;
            @(posedge CLK);
            #1;
            if (CRC !== 7'b0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_priority: CRC not cleared to 0 with enable and bitval high, got %07b", CRC);
            end
            RST = 0;
            Enable = 0;
            BITVAL = 0;
        end
        
        // Verify reset is asynchronous (no need to wait for clock edge)
        begin
            // Load some state
            Enable = 1;
            BITVAL = 1;
            @(posedge CLK);
            #1;
            // Apply reset without waiting for clock edge
            RST = 1;
            #1; // Small delay to check asynchronous behavior
            if (CRC !== 7'b0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] async_reset: CRC not cleared asynchronously, got %07b", CRC);
            end
            RST = 0;
        end
        
        // Final check: after reset, CRC should remain 0 when disabled
        begin
            RST = 1;
            @(posedge CLK);
            #1;
            RST = 0;
            Enable = 0;
            BITVAL = 1;
            @(posedge CLK);
            #1;
            if (CRC !== 7'b0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_disabled: CRC changed after reset with enable low, got %07b", CRC);
            end
        end
        
        // All checks passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] Simulation timeout");
    end

endmodule
