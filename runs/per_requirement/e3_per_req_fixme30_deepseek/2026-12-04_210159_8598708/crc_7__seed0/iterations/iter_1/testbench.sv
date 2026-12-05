`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: CRC not cleared to 0 after reset, got %07b", scenario, CRC); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted: Failed to load non-zero state before reset test"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted_with_enable: CRC not cleared to 0 with enable high, got %07b", CRC); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted_with_bitval: CRC not cleared to 0 with bitval high, got %07b", CRC); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_priority: CRC not cleared to 0 with enable and bitval high, got %07b", CRC); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] async_reset: CRC not cleared asynchronously, got %07b", CRC); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_disabled: CRC changed after reset with enable low, got %07b", CRC); end
            end
        end
        
        // All checks passed
        $display("PASS: [REQ_ASYNC_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_XOR_FEEDBACK_UPDATE =====
module tb_REQ_XOR_FEEDBACK_UPDATE;
    reg __req_done = 1'b0;
    // DUT signals
    logic BITVAL;
    logic Enable;
    logic CLK;
    logic RST;
    logic [6:0] CRC;
    
    // Clock period
    localparam TIME_PERIOD = 10;
    
    // DUT instantiation
    CRC_7 dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );
    
    // Task to apply one clock cycle
    task apply_cycle();
        #(TIME_PERIOD/2);
        CLK = 1;
        #(TIME_PERIOD/2);
        CLK = 0;
    endtask
    
    // Task to initialize DUT
    task init_dut();
        BITVAL = 0;
        Enable = 0;
        CLK = 0;
        RST = 1;
        #(TIME_PERIOD);
        RST = 0;
        #(TIME_PERIOD);
    endtask
    
    // Task to set CRC register to specific value using hierarchical reference
    task set_crc(input [6:0] value);
        // Reset first
        RST = 1;
        #(TIME_PERIOD);
        RST = 0;
        #(TIME_PERIOD);
        
        // Force the internal CRC register directly
        dut.CRC = value;
        #(1);
    endtask
    
    // Task to check CRC value
    task check_crc(input [6:0] expected, input string scenario);
        if (CRC !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] %s: Expected CRC = %07b, got %07b", scenario, expected, CRC); end
        end
    endtask
    
    // Test scenario: enabled_feedback_zero
    // inv = 0 when BITVAL=0 and CRC[6]=0
    task test_enabled_feedback_zero();
        string scenario = "enabled_feedback_zero";
        
        // Set CRC to 0x00 (CRC[6]=0)
        set_crc(7'b0000000);
        
        // Apply BITVAL=0, Enable=1
        BITVAL = 0;
        Enable = 1;
        apply_cycle();
        Enable = 0;
        
        // Expected: inv = 0
        //           CRC[3] = CRC[2] XOR inv = 0 XOR 0 = 0
        //           CRC[0] = inv = 0
        //           Other bits shift right: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[2]=0, CRC[1]=0
        //           Result: 0000000
        check_crc(7'b0000000, scenario);
    endtask
    
    // Test scenario: enabled_feedback_one
    // inv = 1 when BITVAL=1 and CRC[6]=0
    task test_enabled_feedback_one();
        string scenario = "enabled_feedback_one";
        
        // Set CRC to 0x00 (CRC[6]=0)
        set_crc(7'b0000000);
        
        // Apply BITVAL=1, Enable=1
        BITVAL = 1;
        Enable = 1;
        apply_cycle();
        Enable = 0;
        
        // Expected: inv = 1
        //           CRC[3] = CRC[2] XOR inv = 0 XOR 1 = 1
        //           CRC[0] = inv = 1
        //           Other bits shift right: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[2]=0, CRC[1]=0
        //           Result: 0001001
        check_crc(7'b0001001, scenario);
    endtask
    
    // Test scenario: enabled_feedback_one_from_msb
    // inv = 1 when BITVAL=0 and CRC[6]=1
    task test_enabled_feedback_one_from_msb();
        string scenario = "enabled_feedback_one_from_msb";
        
        // Set CRC to 0x40 (CRC[6]=1)
        set_crc(7'b1000000);
        
        // Apply BITVAL=0, Enable=1
        BITVAL = 0;
        Enable = 1;
        apply_cycle();
        Enable = 0;
        
        // Expected: inv = 0 XOR 1 = 1
        //           CRC[3] = CRC[2] XOR inv = 0 XOR 1 = 1
        //           CRC[0] = inv = 1
        //           Other bits shift right: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[2]=0, CRC[1]=0
        //           Result: 0001001
        check_crc(7'b0001001, scenario);
    endtask
    
    // Test scenario: enabled_feedback_zero_from_both_one
    // inv = 0 when BITVAL=1 and CRC[6]=1
    task test_enabled_feedback_zero_from_both_one();
        string scenario = "enabled_feedback_zero_from_both_one";
        
        // Set CRC to 0x40 (CRC[6]=1)
        set_crc(7'b1000000);
        
        // Apply BITVAL=1, Enable=1
        BITVAL = 1;
        Enable = 1;
        apply_cycle();
        Enable = 0;
        
        // Expected: inv = 1 XOR 1 = 0
        //           CRC[3] = CRC[2] XOR inv = 0 XOR 0 = 0
        //           CRC[0] = inv = 0
        //           Other bits shift right: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[2]=0, CRC[1]=0
        //           Result: 0000000
        check_crc(7'b0000000, scenario);
    endtask
    
    // Main test flow
    initial begin
        init_dut();
        
        // Run all test scenarios
        test_enabled_feedback_zero();
        test_enabled_feedback_one();
        test_enabled_feedback_one_from_msb();
        test_enabled_feedback_zero_from_both_one();
        
        // All tests passed
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module crc_7_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_XOR_FEEDBACK_UPDATE u_REQ_XOR_FEEDBACK_UPDATE();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_XOR_FEEDBACK_UPDATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
