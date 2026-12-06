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
    integer test_count = 0;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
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
    
    // Task to apply reset
    task apply_reset();
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to perform bit test operation
    // bit_num: 0-7, set: 1 for set test, 0 for clear test
    // tst_en: 1 to enable test, 0 for no test
    task test_bit(input [2:0] bit_num, input set, input tst_en);
        logic [7:0] mask;
        logic expected_g;
        
        // Build mask
        mask = 8'h01 << bit_num;
        
        // Set up ALU_Op for bit test
        // ALU_Op[8] = Tst, ALU_Op[7] = Set (from spec)
        ALU_Op = 12'h000;
        ALU_Op[8] = tst_en;
        ALU_Op[7] = set;
        // Set bit select in ALU_Op[2:0] (based on spec Bit signal)
        ALU_Op[2:0] = bit_num;
        
        // Set DI with test pattern
        DI = mask; // Set the bit being tested
        
        // Calculate expected g
        if (tst_en) begin
            if (set)
                expected_g = 1'b1; // Test if bit is set
            else
                expected_g = 1'b0; // Test if bit is clear
        end else begin
            expected_g = 1'b0; // No test, g should be 0
        end
        
        // Apply stimulus
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        
        // Check g output
        if (g !== expected_g) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch: expected %b, got %b (bit=%0d, set=%0b, tst=%0b)", 
                   expected_g, g, bit_num, set, tst_en);
        end
        
        // Test with bit absent
        DI = ~mask; // Clear the bit being tested
        @(posedge Clk);
        #1;
        
        // Calculate expected g for absent bit
        if (tst_en) begin
            if (set)
                expected_g = 1'b0; // Bit not set
            else
                expected_g = 1'b1; // Bit is clear
        end else begin
            expected_g = 1'b0;
        end
        
        if (g !== expected_g) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch (absent bit): expected %b, got %b (bit=%0d, set=%0b, tst=%0b)", 
                   expected_g, g, bit_num, set, tst_en);
        end
        
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Apply reset
        apply_reset();
        
        // Test scenario: test_set_bit_present
        // Test bit 0 with set=1, tst=1, bit present
        test_bit(3'd0, 1'b1, 1'b1);
        
        // Test scenario: test_set_bit_absent
        // Test bit 1 with set=1, tst=1, bit absent
        test_bit(3'd1, 1'b1, 1'b1);
        
        // Test scenario: test_clear_bit_present
        // Test bit 2 with set=0, tst=1, bit present
        test_bit(3'd2, 1'b0, 1'b1);
        
        // Test scenario: test_clear_bit_absent
        // Test bit 3 with set=0, tst=1, bit absent
        test_bit(3'd3, 1'b0, 1'b1);
        
        // Test scenario: no_test
        // Test bit 4 with set=1, tst=0
        test_bit(3'd4, 1'b1, 1'b0);
        
        // Test all bits for completeness
        for (int i = 0; i < 8; i++) begin
            test_bit(i[2:0], 1'b1, 1'b1); // Set test
            test_bit(i[2:0], 1'b0, 1'b1); // Clear test
            test_bit(i[2:0], 1'b1, 1'b0); // No test
        end
        
        // Additional edge cases
        // Test with all bits set
        DI = 8'hFF;
        ALU_Op = 12'h080; // Tst=1, Set=1, bit=0
        CE = 1;
        @(posedge Clk);
        #1;
        if (g !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch with all bits set");
        end
        
        // Test with all bits clear
        DI = 8'h00;
        ALU_Op = 12'h080; // Tst=1, Set=1, bit=0
        @(posedge Clk);
        #1;
        if (g !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch with all bits clear");
        end
        
        // Test clear with all bits set
        DI = 8'hFF;
        ALU_Op = 12'h040; // Tst=1, Set=0, bit=0
        @(posedge Clk);
        #1;
        if (g !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch clear test with all bits set");
        end
        
        // Test clear with all bits clear
        DI = 8'h00;
        ALU_Op = 12'h040; // Tst=1, Set=0, bit=0
        @(posedge Clk);
        #1;
        if (g !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch clear test with all bits clear");
        end
        
        // Test no_test with various DI values
        for (int i = 0; i < 8; i++) begin
            DI = 8'h01 << i;
            ALU_Op = 12'h000; // Tst=0
            @(posedge Clk);
            #1;
            if (g !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g should be 0 when Tst=0 (DI=%02h)", DI);
            end
        end
        
        // Disable CE and verify no change
        CE = 0;
        DI = 8'hFF;
        ALU_Op = 12'h080;
        @(posedge Clk);
        #1;
        // g should remain at last value (0 from previous test)
        if (g !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g changed when CE=0");
        end
        
        $display("PASS: [REQ_ALU_BIT_TEST]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] Simulation timeout");
    end

endmodule
