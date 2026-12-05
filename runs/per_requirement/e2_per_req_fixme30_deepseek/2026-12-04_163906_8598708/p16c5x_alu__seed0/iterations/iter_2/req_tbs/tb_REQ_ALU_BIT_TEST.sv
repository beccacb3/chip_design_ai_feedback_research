module tb_REQ_ALU_BIT_TEST;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
    // Testbench local signals
    logic [7:0] expected_DO;
    logic expected_g;
    logic [7:0] expected_W;
    logic expected_Z, expected_DC, expected_C;
    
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
        begin
            Rst = 1;
            CE = 0;
            WE_PSW = 0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to perform bit test operation
    // bit_num: 0-7, set: 1 for test set, 0 for test clear
    // tst: 1 to enable test, 0 for no test
    task do_bit_test(input [2:0] bit_num, input set, input tst);
        begin
            logic [7:0] mask;
            logic [7:0] test_data;
            logic [11:0] op_code;
            
            mask = 8'h01 << bit_num;
            test_data = DI;
            
            // Build ALU_Op for bit test operation
            // Based on specification: ALU_Op[8] is Tst
            // Set signal is derived from ALU_Op[7] (as per DUT implementation)
            // Bit select is in ALU_Op[2:0]
            op_code = 12'h000;
            op_code[8] = tst;
            op_code[7] = set;
            op_code[2:0] = bit_num;
            ALU_Op = op_code;
            
            // Expected g output
            if (tst) begin
                if (set)
                    expected_g = (test_data & mask) != 0;
                else
                    expected_g = (test_data & mask) == 0;
            end else begin
                expected_g = 0;
            end
            
            // Drive inputs
            CE = 1;
            WE_PSW = 0;
            @(negedge Clk);
            
            // Check g output
            if (g !== expected_g) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch: expected %0d, got %0d (bit=%0d, set=%0d, tst=%0d, DI=%0h)",
                       expected_g, g, bit_num, set, tst, DI);
            end
            
            // Check Z_Tst (should be 1 if DO is zero, but DO may not be updated in this test)
            // We'll check DO is not affected by bit test operation
            if (DO !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] DO should be 0 for bit test, got %0h", DO);
            end
            
            CE = 0;
            @(negedge Clk);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        apply_reset();
        
        // Test 1: test_set_bit_present - bit 0 set, DI has bit 0 set
        DI = 8'h01;
        do_bit_test(3'd0, 1'b1, 1'b1);
        
        // Test 2: test_set_bit_absent - bit 1 set, DI has bit 1 clear
        DI = 8'h00;
        do_bit_test(3'd1, 1'b1, 1'b1);
        
        // Test 3: test_clear_bit_present - bit 2 clear, DI has bit 2 set
        DI = 8'h04;
        do_bit_test(3'd2, 1'b0, 1'b1);
        
        // Test 4: test_clear_bit_absent - bit 3 clear, DI has bit 3 clear
        DI = 8'h00;
        do_bit_test(3'd3, 1'b0, 1'b1);
        
        // Test 5: no_test - Tst low, g should be 0 regardless of bit
        DI = 8'hFF;
        do_bit_test(3'd4, 1'b1, 1'b0);
        
        // Test 6: Additional corner - all bits with set test
        for (int i = 0; i < 8; i++) begin
            DI = 8'h01 << i;
            do_bit_test(i[2:0], 1'b1, 1'b1);
        end
        
        // Test 7: Additional corner - all bits with clear test
        for (int i = 0; i < 8; i++) begin
            DI = ~(8'h01 << i);
            do_bit_test(i[2:0], 1'b0, 1'b1);
        end
        
        // Test 8: No test with various DI values
        for (int i = 0; i < 8; i++) begin
            DI = i[2:0];
            do_bit_test(3'd0, 1'b1, 1'b0);
        end
        
        $display("PASS: [REQ_ALU_BIT_TEST]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] Simulation timeout");
    end

endmodule
