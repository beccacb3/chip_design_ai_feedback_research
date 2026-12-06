module tb_REQ_SHIFT_OPERATION;
    logic bitval, enable, clk, rst;
    logic [6:0] crc;
    
    CRC_7 dut(
        .BITVAL(bitval),
        .Enable(enable),
        .CLK(clk),
        .RST(rst),
        .CRC(crc)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to apply one clock cycle with given inputs and check expected CRC
    task apply_and_check(input logic bv, input logic en, input logic rs, 
                         input logic [6:0] expected);
        bitval = bv;
        enable = en;
        rst = rs;
        @(posedge clk);
        #1; // Sample after clock edge settles
        if (crc !== expected) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC mismatch: expected %07b, got %07b", expected, crc);
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        rst = 1;
        enable = 0;
        bitval = 0;
        @(posedge clk);
        #1;
        if (crc !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] Reset failed: expected 0000000, got %07b", crc);
        end
        rst = 0;
    endtask
    
    // Function to compute expected CRC after one shift
    function automatic logic [6:0] compute_expected(input logic [6:0] current, input logic bv);
        logic inv;
        logic [6:0] shifted;
        inv = bv ^ current[6];
        shifted = {inv, current[6:1]}; // Right shift: bit6->bit5, ..., bit0 gets inv
        if (inv) shifted[3] = shifted[3] ^ 1'b1; // XOR at bit 3
        return shifted;
    endfunction
    
    initial begin
        logic [6:0] expected;
        
        // Initialize signals
        bitval = 0;
        enable = 0;
        rst = 0;
        clk = 0;
        
        // Reset DUT
        reset_dut();
        
        // Scenario 1: enabled_shift_with_bitval_zero
        // Start with known state: reset, then load CRC=0x01 via one shift with bitval=1
        // After reset, CRC=0. Shift with bitval=1: inv=1, CRC becomes 0000001
        expected = compute_expected(7'b0000000, 1'b1);
        apply_and_check(1, 1, 0, expected);
        // Now shift with bitval=0: inv=0^0=0, CRC becomes 0000000
        expected = compute_expected(expected, 1'b0);
        apply_and_check(0, 1, 0, expected);
        
        // Scenario 2: enabled_shift_with_bitval_one
        // Continue from CRC=0, shift with bitval=1: inv=1, CRC becomes 0000001
        expected = compute_expected(expected, 1'b1);
        apply_and_check(1, 1, 0, expected);
        // Shift with bitval=1 again: inv=1^0=1, CRC becomes 1000001
        expected = compute_expected(expected, 1'b1);
        apply_and_check(1, 1, 0, expected);
        
        // Scenario 3: enabled_shift_with_crc_msb_set
        // Reset and load CRC with MSB set
        reset_dut();
        // Load CRC=0x40 by shifting with bitval=1 from reset state
        expected = compute_expected(7'b0000000, 1'b1);
        apply_and_check(1, 1, 0, expected);
        // Now CRC MSB is set. Shift with bitval=0: inv=0^1=1, CRC becomes 1000001
        expected = compute_expected(expected, 1'b0);
        apply_and_check(0, 1, 0, expected);
        // Shift with bitval=1: inv=1^1=0, CRC becomes 0100000
        expected = compute_expected(expected, 1'b1);
        apply_and_check(1, 1, 0, expected);
        
        // Verify enable=0 maintains state
        apply_and_check(0, 0, 0, expected);
        
        // Verify reset overrides enable
        apply_and_check(1, 1, 1, 7'b0000000);
        
        $display("PASS: [REQ_SHIFT_OPERATION]");
        $finish;
    end
    
endmodule
