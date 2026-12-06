`timescale 1ns/1ps

module tb_REQ_SHIFT_OPERATION;
    // DUT signals
    logic BITVAL;
    logic Enable;
    logic CLK;
    logic RST;
    logic [6:0] CRC;
    
    // Expected CRC value
    logic [6:0] expected_CRC;
    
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
    
    // Task to apply one clock edge with given inputs
    task automatic apply_clock_edge(input bit bitval, input bit enable, input bit rst);
        // Drive inputs before clock edge
        BITVAL = bitval;
        Enable = enable;
        RST = rst;
        // Wait for rising edge
        @(posedge CLK);
        // Sample after edge settles
        #1;
    endtask
    
    // Task to check CRC value
    task automatic check_crc(input logic [6:0] expected, input string scenario);
        if (CRC !== expected) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] %s: Expected CRC = %07b, got %07b", scenario, expected, CRC);
        end
    endtask
    
    // Task to compute expected CRC after shift
    // RTL shifts toward higher bit indices (left shift in Verilog notation)
    // Feedback goes into bit 0, and bit 3 is XORed with inv
    task automatic compute_expected(input bit bitval, input logic [6:0] current_crc, output logic [6:0] next_crc);
        logic inv;
        inv = bitval ^ current_crc[6];
        next_crc = current_crc << 1;  // Shift toward higher bit indices
        next_crc[0] = inv;            // Feedback into LSB
        if (inv) begin
            next_crc[3] = next_crc[3] ^ 1'b1;  // Polynomial tap at bit 3
        end
    endtask
    
    // Main test sequence
    initial begin
        logic [6:0] temp_crc;
        
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 1;
        expected_CRC = 7'b0000000;
        
        // Apply reset
        apply_clock_edge(0, 0, 1);
        check_crc(7'b0000000, "Reset");
        
        // Test 1: enabled_shift_with_bitval_zero
        // Start from reset state, shift with bitval=0
        RST = 0;
        apply_clock_edge(0, 0, 0); // Disable first, ensure no shift
        check_crc(7'b0000000, "Disabled no shift");
        
        // Enable with bitval=0, CRC=0
        expected_CRC = 7'b0000000;
        apply_clock_edge(0, 1, 0);
        compute_expected(0, expected_CRC, temp_crc);
        expected_CRC = temp_crc;
        check_crc(expected_CRC, "enabled_shift_with_bitval_zero");
        
        // Test 2: enabled_shift_with_bitval_one
        // Now shift with bitval=1
        apply_clock_edge(1, 1, 0);
        compute_expected(1, expected_CRC, temp_crc);
        expected_CRC = temp_crc;
        check_crc(expected_CRC, "enabled_shift_with_bitval_one");
        
        // Test 3: enabled_shift_with_crc_msb_set
        // Set up a state where MSB is set
        // From current state, shift with bitval=1 until MSB is set
        // We'll do a few shifts to ensure MSB gets set
        for (int i = 0; i < 7; i++) begin
            apply_clock_edge(1, 1, 0);
            compute_expected(1, expected_CRC, temp_crc);
            expected_CRC = temp_crc;
            check_crc(expected_CRC, "enabled_shift_with_crc_msb_set setup");
        end
        
        // Now MSB should be set, test shift with bitval=0
        if (expected_CRC[6] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] Setup failed: MSB not set");
        end
        
        // Shift with bitval=0 when MSB is set
        apply_clock_edge(0, 1, 0);
        compute_expected(0, expected_CRC, temp_crc);
        expected_CRC = temp_crc;
        check_crc(expected_CRC, "enabled_shift_with_crc_msb_set");
        
        // Additional test: verify enable=0 maintains state
        apply_clock_edge(1, 0, 0);
        check_crc(expected_CRC, "Disabled maintains state");
        
        // Additional test: verify reset overrides enable
        apply_clock_edge(1, 1, 1);
        check_crc(7'b0000000, "Reset overrides enable");
        
        // All tests passed
        $display("PASS: [REQ_SHIFT_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] Simulation timeout");
    end

endmodule
