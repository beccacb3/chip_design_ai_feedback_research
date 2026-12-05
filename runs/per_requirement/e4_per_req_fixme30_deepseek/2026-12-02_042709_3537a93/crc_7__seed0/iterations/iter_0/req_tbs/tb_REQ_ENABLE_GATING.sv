`timescale 1ns/1ps

module tb_REQ_ENABLE_GATING;
    // DUT signals
    reg BITVAL;
    reg Enable;
    reg CLK;
    reg RST;
    wire [6:0] CRC;
    
    // Expected CRC value
    reg [6:0] expected_crc;
    
    // Clock generation
    initial CLK = 0;
    always #5 CLK = ~CLK;
    
    // DUT instantiation
    CRC_7 dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );
    
    // Task to apply reset
    task apply_reset();
        begin
            RST = 1;
            Enable = 0;
            BITVAL = 0;
            @(negedge CLK);
            @(posedge CLK);
            @(negedge CLK);
            RST = 0;
            expected_crc = 7'b0000000;
        end
    endtask
    
    // Task to check CRC value
    task check_crc(input [6:0] expected, input string scenario);
        begin
            @(negedge CLK);
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_ENABLE_GATING] %s: CRC mismatch. Expected %07b, got %07b", 
                       scenario, expected, CRC);
            end
        end
    endtask
    
    // Task to load a known CRC state by shifting bits
    task load_crc(input [6:0] initial_crc);
        integer i;
        begin
            // Reset first
            apply_reset();
            // Load initial CRC by shifting bits with Enable high
            Enable = 1;
            for (i = 0; i < 7; i = i + 1) begin
                BITVAL = initial_crc[6-i];
                @(negedge CLK);
                @(posedge CLK);
            end
            // Now CRC should equal initial_crc (since we shifted in the bits)
            expected_crc = initial_crc;
            @(negedge CLK);
            if (CRC !== expected_crc) begin
                $fatal(1, "FAIL: [REQ_ENABLE_GATING] load_crc: Failed to load CRC state");
            end
        end
    endtask
    
    // Test 1: disabled_with_bitval_zero
    task test_disabled_with_bitval_zero();
        begin
            $display("  Testing disabled_with_bitval_zero...");
            apply_reset();
            // Load a known CRC state
            load_crc(7'b1010101);
            // Disable with BITVAL=0
            Enable = 0;
            BITVAL = 0;
            @(negedge CLK);
            @(posedge CLK);
            // CRC should remain unchanged
            check_crc(expected_crc, "disabled_with_bitval_zero");
        end
    endtask
    
    // Test 2: disabled_with_bitval_one
    task test_disabled_with_bitval_one();
        begin
            $display("  Testing disabled_with_bitval_one...");
            apply_reset();
            // Load a known CRC state
            load_crc(7'b1100110);
            // Disable with BITVAL=1
            Enable = 0;
            BITVAL = 1;
            @(negedge CLK);
            @(posedge CLK);
            // CRC should remain unchanged
            check_crc(expected_crc, "disabled_with_bitval_one");
        end
    endtask
    
    // Test 3: disabled_with_nonzero_crc
    task test_disabled_with_nonzero_crc();
        begin
            $display("  Testing disabled_with_nonzero_crc...");
            apply_reset();
            // Load a nonzero CRC state
            load_crc(7'b1111111);
            // Disable with BITVAL=1
            Enable = 0;
            BITVAL = 1;
            @(negedge CLK);
            @(posedge CLK);
            // CRC should remain unchanged
            check_crc(expected_crc, "disabled_with_nonzero_crc");
            
            // Also test with BITVAL=0
            BITVAL = 0;
            @(negedge CLK);
            @(posedge CLK);
            check_crc(expected_crc, "disabled_with_nonzero_crc_bitval0");
        end
    endtask
    
    // Test 4: Verify that enabling resumes calculation correctly
    task test_enable_resume();
        begin
            $display("  Testing enable resume after disable...");
            apply_reset();
            // Load a known CRC state
            load_crc(7'b0101010);
            // Disable for a few cycles
            Enable = 0;
            BITVAL = 1;
            @(negedge CLK);
            @(posedge CLK);
            @(negedge CLK);
            @(posedge CLK);
            check_crc(expected_crc, "enable_resume_disable_check");
            
            // Now enable and process a bit
            Enable = 1;
            BITVAL = 1;
            @(negedge CLK);
            @(posedge CLK);
            // Compute expected: shift right, inv = BITVAL ^ CRC[6]
            // CRC[6] was 0, so inv = 1
            // New CRC = {0, CRC[6:1]} ^ (inv ? 7'b0001000 : 0)
            // CRC was 0101010, shifted = 0010101, XOR with 0001000 = 0011101
            expected_crc = 7'b0011101;
            check_crc(expected_crc, "enable_resume_after_disable");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_ENABLE_GATING tests...");
        
        // Run all test scenarios
        test_disabled_with_bitval_zero();
        test_disabled_with_bitval_one();
        test_disabled_with_nonzero_crc();
        test_enable_resume();
        
        $display("PASS: [REQ_ENABLE_GATING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ENABLE_GATING] Test timeout");
    end

endmodule
