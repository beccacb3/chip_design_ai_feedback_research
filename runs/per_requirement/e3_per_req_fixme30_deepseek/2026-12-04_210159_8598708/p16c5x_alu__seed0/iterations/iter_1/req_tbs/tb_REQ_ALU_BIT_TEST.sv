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
    // bit_present: 1 if the bit is set in DI, 0 if clear
    task test_bit(input [2:0] bit_num, input set, input tst_en, input bit_present);
        logic [7:0] mask;
        logic expected_g;
        
        // Build mask
        mask = 8'h01 << bit_num;
        
        // Set up ALU_Op for bit test
        // ALU_Op[8] = Tst, ALU_Op[7] = Set
        // Bit select field is ALU_Op[6:4] (based on typical PIC ALU encoding)
        ALU_Op = 12'h000;
        ALU_Op[8] = tst_en;
        ALU_Op[7] = set;
        ALU_Op[6:4] = bit_num;
        
        // Set DI with test pattern
        if (bit_present)
            DI = mask; // Set the bit being tested
        else
            DI = ~mask; // Clear the bit being tested
        
        // Calculate expected g
        if (tst_en) begin
            if (set)
                expected_g = bit_present; // Test if bit is set
            else
                expected_g = ~bit_present; // Test if bit is clear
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
            $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch: expected %b, got %b (bit=%0d, set=%0b, tst=%0b, present=%0b)", 
                   expected_g, g, bit_num, set, tst_en, bit_present);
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
        
        // Test all scenarios for all bits
        for (int i = 0; i < 8; i++) begin
            // test_set_bit_present
            test_bit(i[2:0], 1'b1, 1'b1, 1'b1);
            
            // test_set_bit_absent
            test_bit(i[2:0], 1'b1, 1'b1, 1'b0);
            
            // test_clear_bit_present
            test_bit(i[2:0], 1'b0, 1'b1, 1'b1);
            
            // test_clear_bit_absent
            test_bit(i[2:0], 1'b0, 1'b1, 1'b0);
            
            // no_test with bit present
            test_bit(i[2:0], 1'b1, 1'b0, 1'b1);
            
            // no_test with bit absent
            test_bit(i[2:0], 1'b0, 1'b0, 1'b0);
        end
        
        // Additional edge cases
        // Test with all bits set
        DI = 8'hFF;
        ALU_Op = 12'h080; // Tst=1, Set=1, bit=0 (ALU_Op[6:4]=000)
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
