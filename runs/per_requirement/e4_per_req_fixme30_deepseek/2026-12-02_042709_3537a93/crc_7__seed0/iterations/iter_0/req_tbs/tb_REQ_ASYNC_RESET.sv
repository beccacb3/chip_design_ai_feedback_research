`timescale 1ns/1ps

module tb_REQ_ASYNC_RESET;
    // DUT signals
    logic BITVAL;
    logic Enable;
    logic CLK;
    logic RST;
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
    task check_reset(input string scenario);
        // Apply reset
        RST = 1;
        // Drive other inputs to worst-case values
        BITVAL = 1'b1;
        Enable = 1'b1;
        // Wait for reset to take effect (async, but give time)
        #1;
        // Check reset value
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: CRC = %07b, expected 0000000", scenario, CRC);
        end
        // Deassert reset
        RST = 0;
        #1;
    endtask
    
    // Task to setup non-reset state
    task setup_non_reset_state();
        // Initialize inputs
        BITVAL = 0;
        Enable = 0;
        RST = 0;
        // Wait a few clocks to let any state settle
        repeat (2) @(posedge CLK);
        #1;
    endtask
    
    // Test procedure
    initial begin
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 0;
        
        // Wait for initial stabilization
        #10;
        
        // Scenario 1: reset_asserted
        // Test basic reset functionality
        setup_non_reset_state();
        // First, create some non-zero state
        Enable = 1;
        BITVAL = 1;
        repeat (3) @(posedge CLK);
        #1;
        // Verify we have non-zero state
        if (CRC === 7'b0) begin
            $display("Note: CRC is zero after setup, continuing with reset test");
        end
        // Now test reset
        check_reset("reset_asserted");
        
        // Scenario 2: reset_asserted_with_enable
        // Test reset while enable is high
        setup_non_reset_state();
        // Create some state
        Enable = 1;
        BITVAL = 1;
        repeat (2) @(posedge CLK);
        #1;
        // Assert reset while enable is still high
        check_reset("reset_asserted_with_enable");
        
        // Scenario 3: reset_asserted_with_bitval
        // Test reset with bitval high
        setup_non_reset_state();
        // Create some state
        Enable = 1;
        BITVAL = 1;
        repeat (2) @(posedge CLK);
        #1;
        // Assert reset with bitval high
        RST = 1;
        BITVAL = 1;
        Enable = 1;
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted_with_bitval: CRC = %07b, expected 0000000", CRC);
        end
        RST = 0;
        #1;
        
        // Additional check: reset priority over enable
        // Verify that reset takes priority even when enable is high
        setup_non_reset_state();
        // Create non-zero state
        Enable = 1;
        BITVAL = 1;
        repeat (3) @(posedge CLK);
        #1;
        // Assert reset and enable simultaneously
        RST = 1;
        Enable = 1;
        BITVAL = 1;
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_priority: CRC = %07b, expected 0000000", CRC);
        end
        RST = 0;
        #1;
        
        // Additional check: reset priority over data processing
        // Verify that reset clears even if data is being processed
        setup_non_reset_state();
        // Create non-zero state
        Enable = 1;
        BITVAL = 1;
        repeat (3) @(posedge CLK);
        #1;
        // Assert reset while data is being processed
        RST = 1;
        Enable = 1;
        BITVAL = 1;
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_priority_data: CRC = %07b, expected 0000000", CRC);
        end
        RST = 0;
        #1;
        
        // Verify that after reset, normal operation can resume
        setup_non_reset_state();
        // Assert reset
        RST = 1;
        #1;
        RST = 0;
        #1;
        // Now process some data
        Enable = 1;
        BITVAL = 1;
        @(posedge CLK);
        #1;
        // CRC should be non-zero after processing
        if (CRC === 7'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_operation: CRC remains zero after processing data");
        end
        
        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end
    
    // Monitor for unexpected reset behavior
    always @(posedge CLK) begin
        if (RST && (CRC !== 7'b0)) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not cleared on clock edge when RST is high: CRC = %07b", CRC);
        end
    end
    
endmodule
