`timescale 1ns/1ps

module tb_REQ_ALU_BIT_TEST;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
    // Testbench control
    integer errors = 0;
    
    // DUT instantiation
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to apply stimulus and check g output
    task automatic check_bit_test(
        input [7:0] di_value,
        input [2:0] bit_pos,
        input set_high,      // 1 = test for set, 0 = test for clear
        input tst_enable,    // 1 = test enabled, 0 = no test
        input [7:0] expected_mask,
        input string test_name
    );
        logic expected_g;
        logic [7:0] mask;
        logic [11:0] op;
        
        // Build ALU_Op for bit test
        // ALU_Op[8] = Tst, ALU_Op[7] = Set, ALU_Op[2:0] = Bit
        op = 12'b0;
        op[8] = tst_enable;
        op[7] = set_high;
        op[2:0] = bit_pos;
        
        // Compute expected g
        mask = 8'b1 << bit_pos;
        if (tst_enable) begin
            if (set_high)
                expected_g = (di_value & mask) != 0;
            else
                expected_g = (di_value & mask) == 0;
        end else begin
            expected_g = 0;
        end
        
        // Apply stimulus
        @(negedge Clk);
        Rst = 0;
        CE = 1;
        WE_PSW = 0;
        ALU_Op = op;
        DI = di_value;
        KI = 8'b0;
        
        // Wait for combinational logic to settle
        #1;
        
        // Check g output
        if (g !== expected_g) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] %s: g = %b, expected %b (DI=%02h, bit=%0d, set=%b, tst=%b)",
                   test_name, g, expected_g, di_value, bit_pos, set_high, tst_enable);
        end
        
        // Check Z_Tst (should be 1 if DO is zero, but DO may not be updated yet)
        // We'll check DO after clock edge
        @(posedge Clk);
        #1;
        
        // Check DO is zero for bit test operations (per spec, DO not specified for bit test)
        // Just verify no crash and g remains stable
        if (g !== expected_g) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] %s: g changed after clock edge", test_name);
        end
        
        $display("INFO: [REQ_ALU_BIT_TEST] %s passed (g=%b)", test_name, g);
    endtask
    
    // Reset task
    task automatic reset_dut();
        @(negedge Clk);
        Rst = 1;
        CE = 0;
        ALU_Op = 12'b0;
        DI = 8'b0;
        KI = 8'b0;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(negedge Clk);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        ALU_Op = 12'b0;
        DI = 8'b0;
        KI = 8'b0;
        WE_PSW = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: test_set_bit_present - Set bit 3, test for set, bit is present
        check_bit_test(8'b00001000, 3, 1, 1, 8'b00001000, "test_set_bit_present");
        
        // Test 2: test_set_bit_absent - Set bit 3, test for set, bit is absent
        check_bit_test(8'b00000000, 3, 1, 1, 8'b00001000, "test_set_bit_absent");
        
        // Test 3: test_clear_bit_present - Set bit 5, test for clear, bit is present
        check_bit_test(8'b00100000, 5, 0, 1, 8'b00100000, "test_clear_bit_present");
        
        // Test 4: test_clear_bit_absent - Clear bit 5, test for clear, bit is absent
        check_bit_test(8'b00000000, 5, 0, 1, 8'b00100000, "test_clear_bit_absent");
        
        // Test 5: no_test - Tst=0, g should be 0 regardless of bit value
        check_bit_test(8'b00001000, 3, 1, 0, 8'b00001000, "no_test_set");
        check_bit_test(8'b00000000, 3, 1, 0, 8'b00001000, "no_test_clear");
        
        // Additional corner cases
        // Test all bit positions
        for (int i = 0; i < 8; i++) begin
            // Test set with bit present
            check_bit_test(8'b1 << i, i, 1, 1, 8'b1 << i, $sformatf("set_bit_pos_%0d_present", i));
            // Test set with bit absent
            check_bit_test(8'b0, i, 1, 1, 8'b1 << i, $sformatf("set_bit_pos_%0d_absent", i));
            // Test clear with bit present
            check_bit_test(8'b1 << i, i, 0, 1, 8'b1 << i, $sformatf("clear_bit_pos_%0d_present", i));
            // Test clear with bit absent
            check_bit_test(8'b0, i, 0, 1, 8'b1 << i, $sformatf("clear_bit_pos_%0d_absent", i));
            // Test no_test
            check_bit_test(8'b1 << i, i, 1, 0, 8'b1 << i, $sformatf("no_test_pos_%0d", i));
        end
        
        // Test with multiple bits set
        check_bit_test(8'b10101010, 0, 1, 1, 8'b00000001, "multi_bit_set_lsb");
        check_bit_test(8'b10101010, 1, 1, 1, 8'b00000010, "multi_bit_set_bit1");
        check_bit_test(8'b10101010, 7, 1, 1, 8'b10000000, "multi_bit_set_msb");
        check_bit_test(8'b10101010, 0, 0, 1, 8'b00000001, "multi_bit_clear_lsb");
        check_bit_test(8'b10101010, 1, 0, 1, 8'b00000010, "multi_bit_clear_bit1");
        check_bit_test(8'b10101010, 7, 0, 1, 8'b10000000, "multi_bit_clear_msb");
        
        // Test with all bits set
        check_bit_test(8'b11111111, 4, 1, 1, 8'b00010000, "all_bits_set_test");
        check_bit_test(8'b11111111, 4, 0, 1, 8'b00010000, "all_bits_clear_test");
        
        // Test with all bits clear
        check_bit_test(8'b00000000, 2, 1, 1, 8'b00000100, "all_bits_clear_set_test");
        check_bit_test(8'b00000000, 2, 0, 1, 8'b00000100, "all_bits_clear_clear_test");
        
        // Test no_test with various DI values
        check_bit_test(8'b11111111, 0, 1, 0, 8'b00000001, "no_test_all_ones");
        check_bit_test(8'b00000000, 0, 1, 0, 8'b00000001, "no_test_all_zeros");
        check_bit_test(8'b10101010, 3, 0, 0, 8'b00001000, "no_test_mixed");
        
        $display("PASS: [REQ_ALU_BIT_TEST]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] Testbench timeout");
    end

endmodule
