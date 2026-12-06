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
    
    initial begin
        // Initialize signals
        bitval = 0;
        enable = 0;
        rst = 0;
        clk = 0;
        
        // Reset DUT
        reset_dut();
        
        // Scenario 1: enabled_shift_with_bitval_zero
        // Start with known state: reset, then load CRC=0x01 via one shift with bitval=1
        // After reset, CRC=0. Shift with bitval=1: inv=1^0=1, CRC becomes 0x40 | (0>>1) ^ (1<<3) = 0x48
        apply_and_check(1, 1, 0, 7'b1001000);
        // Now shift with bitval=0: inv=0^1=1, CRC becomes 0x20 | (0x48>>1) ^ (1<<3) = 0x28
        apply_and_check(0, 1, 0, 7'b0101000);
        
        // Scenario 2: enabled_shift_with_bitval_one
        // Continue from CRC=0x28, shift with bitval=1: inv=1^0=1, CRC becomes 0x14 | (0x28>>1) ^ (1<<3) = 0x1C
        apply_and_check(1, 1, 0, 7'b0011100);
        // Shift with bitval=1 again: inv=1^0=1, CRC becomes 0x0E | (0x1C>>1) ^ (1<<3) = 0x16
        apply_and_check(1, 1, 0, 7'b0010110);
        
        // Scenario 3: enabled_shift_with_crc_msb_set
        // Reset and load CRC with MSB set
        reset_dut();
        // Load CRC=0x40 by shifting with bitval=1 from reset state
        apply_and_check(1, 1, 0, 7'b1001000);
        // Now CRC MSB is set. Shift with bitval=0: inv=0^1=1, CRC becomes 0x20 | (0x48>>1) ^ (1<<3) = 0x28
        apply_and_check(0, 1, 0, 7'b0101000);
        // Shift with bitval=1: inv=1^0=1, CRC becomes 0x14 | (0x28>>1) ^ (1<<3) = 0x1C
        apply_and_check(1, 1, 0, 7'b0011100);
        
        // Verify enable=0 maintains state
        apply_and_check(0, 0, 0, 7'b0011100);
        
        // Verify reset overrides enable
        apply_and_check(1, 1, 1, 7'b0000000);
        
        $display("PASS: [REQ_SHIFT_OPERATION]");
        $finish;
    end
    
endmodule
