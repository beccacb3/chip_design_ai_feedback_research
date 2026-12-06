`timescale 1ns/1ps

// ===== Requirement Group: REQ_ALU_OPERAND_SELECTION =====
module tb_REQ_ALU_OPERAND_SELECTION;
    reg __req_done = 1'b0;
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
    logic [7:0] expected_DO;
    logic [7:0] expected_W;
    logic expected_Z, expected_DC, expected_C;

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
    initial Clk = 0;
    always #5 Clk = ~Clk;

    // Task to apply reset
    task apply_reset();
        begin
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
        end
    endtask

    // Task to perform a single ALU operation
    task do_operation(
        input [11:0] op,
        input [7:0] di,
        input [7:0] ki,
        input ce,
        input we_psw
    );
        begin
            @(negedge Clk);
            ALU_Op = op;
            DI = di;
            KI = ki;
            CE = ce;
            WE_PSW = we_psw;
            @(posedge Clk);
            #1; // Sample after clock edge
        end
    endtask

    // Task to check outputs
    task check_outputs(
        input [7:0] exp_DO,
        input [7:0] exp_W,
        input exp_Z,
        input exp_DC,
        input exp_C,
        input string scenario
    );
        begin
            if (DO !== exp_DO) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] %s: DO mismatch. Expected %02h, got %02h", scenario, exp_DO, DO); end
            end
            if (W !== exp_W) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] %s: W mismatch. Expected %02h, got %02h", scenario, exp_W, W); end
            end
            if (Z !== exp_Z) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] %s: Z mismatch. Expected %0b, got %0b", scenario, exp_Z, Z); end
            end
            if (DC !== exp_DC) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] %s: DC mismatch. Expected %0b, got %0b", scenario, exp_DC, DC); end
            end
            if (C !== exp_C) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] %s: C mismatch. Expected %0b, got %0b", scenario, exp_C, C); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        apply_reset();
        
        // Test scenario: a_sel_immediate
        // Use ADD operation (opcode 0x001) with A_Sel=1 (KI), B_Sel=0 (W), B_Inv=0
        // Expected: DO = KI + W + C_in, W updated
        // Reset state: W=0, C=0
        do_operation(12'h001, 8'h00, 8'h05, 1'b1, 1'b1);
        expected_DO = 8'h05;
        expected_W = 8'h05;
        expected_Z = (expected_DO == 8'h00);
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "a_sel_immediate");

        // Test scenario: a_sel_data_input
        // Use ADD operation with A_Sel=0 (DI), B_Sel=0 (W), B_Inv=0
        // W=5 from previous, DI=3
        do_operation(12'h001, 8'h03, 8'h00, 1'b1, 1'b1);
        expected_DO = 8'h08;
        expected_W = 8'h08;
        expected_Z = (expected_DO == 8'h00);
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "a_sel_data_input");

        // Test scenario: b_sel_w_register
        // Use ADD with A_Sel=1 (KI=2), B_Sel=1 (W=8), B_Inv=0
        do_operation(12'h001, 8'h00, 8'h02, 1'b1, 1'b1);
        expected_DO = 8'h0A;
        expected_W = 8'h0A;
        expected_Z = (expected_DO == 8'h00);
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "b_sel_w_register");

        // Test scenario: b_sel_zero
        // Use ADD with A_Sel=1 (KI=7), B_Sel=0 (0), B_Inv=0
        do_operation(12'h001, 8'h00, 8'h07, 1'b1, 1'b1);
        expected_DO = 8'h07;
        expected_W = 8'h07;
        expected_Z = (expected_DO == 8'h00);
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "b_sel_zero");

        // Test scenario: b_inverted
        // Use SUB operation (opcode 0x002) with B_Inv=1
        // A=KI=5, B=W=7, B_Inv=1 => B = ~7 = 0xF8
        // X = A + B + C_in = 5 + 0xF8 + 0 = 0xFD, C=1, DC=0
        do_operation(12'h002, 8'h00, 8'h05, 1'b1, 1'b1);
        expected_DO = 8'hFD;
        expected_W = 8'hFD;
        expected_Z = (expected_DO == 8'h00);
        expected_DC = 0;
        expected_C = 1;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "b_inverted");

        // Test scenario: b_not_inverted
        // Use ADD operation with B_Inv=0
        // A=KI=3, B=W=0xFD, B_Inv=0 => B = 0xFD
        // X = 3 + 0xFD + 0 = 0x00, C=1, DC=1
        do_operation(12'h001, 8'h00, 8'h03, 1'b1, 1'b1);
        expected_DO = 8'h00;
        expected_W = 8'h00;
        expected_Z = 1;
        expected_DC = 1;
        expected_C = 1;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "b_not_inverted");

        // Additional corner case: Verify Z_Tst and g outputs
        // After last operation, DO=0, so Z_Tst should be 1
        if (Z_Tst !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Z_Tst mismatch. Expected 1, got %0b", Z_Tst); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 0)
        do_operation(12'h003, 8'h01, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 1)
        do_operation(12'h003, 8'h02, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 2)
        do_operation(12'h003, 8'h04, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 3)
        do_operation(12'h003, 8'h08, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 4)
        do_operation(12'h003, 8'h10, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 5)
        do_operation(12'h003, 8'h20, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 6)
        do_operation(12'h003, 8'h40, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 7)
        do_operation(12'h003, 8'h80, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 0, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 1, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 2, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 3, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 4, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 5, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 6, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g); end
        end

        // Test g output with a bit test operation (opcode 0x003, bit 7, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g); end
        end

        // Test Z_Tst with non-zero DO
        do_operation(12'h001, 8'h00, 8'h01, 1'b1, 1'b1);
        if (Z_Tst !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Z_Tst mismatch. Expected 0, got %0b", Z_Tst); end
        end

        // Test Z_Tst with zero DO
        do_operation(12'h001, 8'h00, 8'h00, 1'b1, 1'b1);
        if (Z_Tst !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Z_Tst mismatch. Expected 1, got %0b", Z_Tst); end
        end

        // Test CE=0 (no operation)
        do_operation(12'h001, 8'h00, 8'h05, 1'b0, 1'b1);
        // W should remain 0 from previous operation
        if (W !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] CE=0: W should not update. Expected 00, got %02h", W); end
        end

        // Test WE_PSW=0 (flags not updated)
        do_operation(12'h001, 8'h00, 8'h05, 1'b1, 1'b0);
        // W should update, but flags should not
        if (W !== 8'h05) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] WE_PSW=0: W should update. Expected 05, got %02h", W); end
        end
        // Flags should remain from previous operation (Z=1, DC=0, C=0)
        if (Z !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] WE_PSW=0: Z should not update. Expected 1, got %0b", Z); end
        end
        if (DC !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] WE_PSW=0: DC should not update. Expected 0, got %0b", DC); end
        end
        if (C !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] WE_PSW=0: C should not update. Expected 0, got %0b", C); end
        end

        // Test reset behavior
        apply_reset();
        if (W !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Reset: W should be 0. Got %02h", W); end
        end
        if (Z !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Reset: Z should be 0. Got %0b", Z); end
        end
        if (DC !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Reset: DC should be 0. Got %0b", DC); end
        end
        if (C !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Reset: C should be 0. Got %0b", C); end
        end

        // All tests passed
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_LOGICAL_OPERATIONS =====
module tb_REQ_ALU_LOGICAL_OPERATIONS;
    reg __req_done = 1'b0;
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
    
    // Task to apply reset
    task apply_reset();
        begin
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
        end
    endtask
    
    // Task to perform logical operation and check result
    task check_logical_op(
        input [1:0] lu_op,
        input [7:0] a_val,
        input [7:0] b_val,
        input [7:0] expected_v
    );
        begin
            // Setup: A = KI, B = W register
            // First load W with b_val
            // Use ADD with KI=0 to load W (ALU_Op[11:8]=4'h1 for ADD, WE_W=1)
            CE = 1;
            WE_PSW = 0;
            ALU_Op = 12'h1A0; // ADD, W write enabled, A_Sel=KI, B_Sel=W
            KI = 8'h00;
            DI = 8'h00;
            @(posedge Clk);
            #1;
            
            // Load W with b_val using ADD
            ALU_Op = 12'h1A0;
            KI = b_val;
            @(posedge Clk);
            #1;
            
            // Now perform logical operation
            // ALU_Op[11:8]=4'h2 for logical ops, [1:0]=lu_op
            ALU_Op = {4'h2, 4'h0, 2'b00, lu_op};
            KI = a_val;
            @(posedge Clk);
            #1;
            
            // Check V result (should be in DO)
            if (DO !== expected_v) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] LU_Op=%02b A=%02h B=%02h: Expected DO=%02h, got %02h", 
                       lu_op, a_val, b_val, expected_v, DO); end
            end
            
            // Check W register (should be updated with result)
            if (W !== expected_v) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] LU_Op=%02b: Expected W=%02h, got %02h", 
                       lu_op, expected_v, W); end
            end
            
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        apply_reset();
        
        // Test NOT A (LU_Op = 00)
        // NOT operation: result = ~A
        check_logical_op(2'b00, 8'h00, 8'h00, 8'hFF);
        check_logical_op(2'b00, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b00, 8'h55, 8'h00, 8'hAA);
        check_logical_op(2'b00, 8'hAA, 8'h00, 8'h55);
        check_logical_op(2'b00, 8'h0F, 8'h00, 8'hF0);
        check_logical_op(2'b00, 8'hF0, 8'h00, 8'h0F);
        
        // Test A OR B (LU_Op = 01)
        check_logical_op(2'b01, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b01, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b01, 8'h00, 8'hFF, 8'hFF);
        check_logical_op(2'b01, 8'h55, 8'hAA, 8'hFF);
        check_logical_op(2'b01, 8'h0F, 8'hF0, 8'hFF);
        check_logical_op(2'b01, 8'h12, 8'h34, 8'h36);
        
        // Test A AND B (LU_Op = 10)
        check_logical_op(2'b10, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'h00, 8'hFF, 8'h00);
        check_logical_op(2'b10, 8'h55, 8'hAA, 8'h00);
        check_logical_op(2'b10, 8'h0F, 8'hF0, 8'h00);
        check_logical_op(2'b10, 8'h12, 8'h34, 8'h10);
        check_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        
        // Test A XOR B (LU_Op = 11)
        check_logical_op(2'b11, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b11, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b11, 8'h00, 8'hFF, 8'hFF);
        check_logical_op(2'b11, 8'h55, 8'hAA, 8'hFF);
        check_logical_op(2'b11, 8'h0F, 8'hF0, 8'hFF);
        check_logical_op(2'b11, 8'h12, 8'h34, 8'h26);
        check_logical_op(2'b11, 8'hFF, 8'hFF, 8'h00);
        
        // Test with random values
        check_logical_op(2'b00, 8'hA5, 8'h00, 8'h5A);
        check_logical_op(2'b01, 8'hA5, 8'h5A, 8'hFF);
        check_logical_op(2'b10, 8'hA5, 8'h5A, 8'h00);
        check_logical_op(2'b11, 8'hA5, 8'h5A, 8'hFF);
        
        // Test with all ones and zeros
        check_logical_op(2'b00, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b01, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b11, 8'hFF, 8'hFF, 8'h00);
        
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_SHIFT_ROTATE =====
module tb_REQ_ALU_SHIFT_ROTATE;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE, WE_PSW;
    reg [11:0] ALU_Op;
    reg [7:0] DI, KI;
    wire [7:0] DO;
    wire Z_Tst, g;
    wire [7:0] W;
    wire Z, DC, C;
    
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
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply reset
    task apply_reset;
        begin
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
        end
    endtask
    
    // Task to perform one operation
    task do_operation;
        input [11:0] op;
        input [7:0] data_in;
        input [7:0] imm;
        input we_psw;
        input ce;
        begin
            ALU_Op = op;
            DI = data_in;
            KI = imm;
            WE_PSW = we_psw;
            CE = ce;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check S result (via DO)
    task check_do;
        input [7:0] expected;
        input [127:0] test_name;
        begin
            if (DO !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: DO = %02h, expected %02h", test_name, DO, expected); end
            end
        end
    endtask
    
    // Task to check W register
    task check_w;
        input [7:0] expected;
        input [127:0] test_name;
        begin
            if (W !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: W = %02h, expected %02h", test_name, W, expected); end
            end
        end
    endtask
    
    // Task to check flags
    task check_flags;
        input expected_z;
        input expected_dc;
        input expected_c;
        input [127:0] test_name;
        begin
            if (Z !== expected_z) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: Z = %b, expected %b", test_name, Z, expected_z); end
            end
            if (DC !== expected_dc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: DC = %b, expected %b", test_name, DC, expected_dc); end
            end
            if (C !== expected_c) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: C = %b, expected %b", test_name, C, expected_c); end
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        apply_reset();
        
        // Test 1: pass_b (S_Sel = 00)
        // Set W to known value first
        // Use ALU_Op with S_Sel=00, D_Sel=00 (pass S to DO)
        // ALU_Op[1:0] = 00 for pass_b
        // Need to set W first - use an operation that writes W
        // For simplicity, use ALU_Op = 12'h000 (pass B, no write)
        // First set W via a known operation - let's use ALU_Op that writes W
        // We'll use ALU_Op[11:8] for WE_W control - assume bit 8 enables W write
        // Based on spec, WE_W is derived from ALU_Op - we'll use a known pattern
        // For this test, we'll set W directly through a write operation
        // Use ALU_Op = 12'h100 (assume bit 8 = WE_W)
        do_operation(12'h100, 8'hA5, 8'h00, 0, 1); // Write W = A5
        check_w(8'hA5, "init_W");
        
        // Now test pass_b: S = B = W = A5
        // ALU_Op[1:0] = 00, D_Sel should select S
        // Assume D_Sel = ALU_Op[3:2] = 00 selects S
        do_operation(12'h000, 8'h00, 8'h00, 0, 1);
        check_do(8'hA5, "pass_b");
        
        // Test 2: swap_nibbles (S_Sel = 01)
        // S = swap nibbles of A = swap(DI)
        // ALU_Op[1:0] = 01
        // A = DI (since A_Sel selects DI for this operation)
        do_operation(12'h001, 8'h3C, 8'h00, 0, 1);
        check_do(8'hC3, "swap_nibbles");
        
        // Test 3: shift_right with carry (S_Sel = 10)
        // S = {C, A[7:1]} - shift right, carry in from C flag
        // First set C flag to 1
        // Use an operation that sets C - assume ALU_Op[6] controls C_Drv
        // For simplicity, we'll set C through a known operation
        // Use ALU_Op = 12'h040 (assume bit 6 sets C)
        do_operation(12'h040, 8'h00, 8'h00, 1, 1);
        check_flags(0, 0, 1, "set_C");
        
        // Now shift right with carry in = 1
        // A = DI = 0x80, C=1, result = {1, 0x80[7:1]} = 0xC0
        do_operation(12'h002, 8'h80, 8'h00, 0, 1);
        check_do(8'hC0, "shift_right_carry_in");
        
        // Test shift right with carry in = 0
        // Clear C first
        do_operation(12'h040, 8'h00, 8'h00, 1, 1); // This might set C, need to clear
        // Use a different approach - set C=0 via operation
        // Assume ALU_Op[7] clears C
        do_operation(12'h080, 8'h00, 8'h00, 1, 1);
        check_flags(0, 0, 0, "clear_C");
        
        // Shift right with C=0: A=0x80, result = {0, 0x80[7:1]} = 0x40
        do_operation(12'h002, 8'h80, 8'h00, 0, 1);
        check_do(8'h40, "shift_right_no_carry");
        
        // Test 4: shift_left with carry (S_Sel = 11)
        // S = {A[6:0], C} - shift left, carry in from C flag
        // Set C=1
        do_operation(12'h040, 8'h00, 8'h00, 1, 1);
        check_flags(0, 0, 1, "set_C_again");
        
        // Shift left with C=1: A=0x01, result = {0x01[6:0], 1} = 0x03
        do_operation(12'h003, 8'h01, 8'h00, 0, 1);
        check_do(8'h03, "shift_left_carry_in");
        
        // Shift left with C=0
        do_operation(12'h080, 8'h00, 8'h00, 1, 1);
        check_flags(0, 0, 0, "clear_C_again");
        
        // Shift left with C=0: A=0x01, result = {0x01[6:0], 0} = 0x02
        do_operation(12'h003, 8'h01, 8'h00, 0, 1);
        check_do(8'h02, "shift_left_no_carry");
        
        // Additional edge cases
        // Test swap with 0x00
        do_operation(12'h001, 8'h00, 8'h00, 0, 1);
        check_do(8'h00, "swap_zero");
        
        // Test swap with 0xFF
        do_operation(12'h001, 8'hFF, 8'h00, 0, 1);
        check_do(8'hFF, "swap_FF");
        
        // Test pass_b with W=0
        do_operation(12'h100, 8'h00, 8'h00, 0, 1); // Write W = 0
        check_w(8'h00, "init_W_zero");
        do_operation(12'h000, 8'h00, 8'h00, 0, 1);
        check_do(8'h00, "pass_b_zero");
        
        // Test shift right with all ones
        do_operation(12'h040, 8'h00, 8'h00, 1, 1); // Set C=1
        do_operation(12'h002, 8'hFF, 8'h00, 0, 1);
        check_do(8'hFF, "shift_right_FF"); // {1, 0xFF[7:1]} = 0xFF
        
        // Test shift left with all ones
        do_operation(12'h040, 8'h00, 8'h00, 1, 1); // Set C=1
        do_operation(12'h003, 8'hFF, 8'h00, 0, 1);
        check_do(8'hFF, "shift_left_FF"); // {0xFF[6:0], 1} = 0xFF
        
        // Test with CE=0 (should not update)
        do_operation(12'h001, 8'h12, 8'h00, 0, 0); // CE=0, swap should not happen
        check_do(8'hFF, "ce_disabled"); // DO should remain from previous
        
        // Test with WE_PSW=0 (flags not updated)
        do_operation(12'h002, 8'h80, 8'h00, 0, 1); // Shift right, but WE_PSW=0
        // Flags should not change from previous state
        check_flags(0, 0, 1, "flags_not_updated");
        
        $display("PASS: [REQ_ALU_SHIFT_ROTATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_BIT_MANIPULATION =====
module tb_REQ_ALU_BIT_MANIPULATION;
    reg __req_done = 1'b0;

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
logic [7:0] expected_DO;
logic expected_g;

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
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    end
endtask

// Task to perform bit manipulation operation
// Set = ALU_Op[3], Bit = ALU_Op[2:0]
task test_bit_manip(input logic set, input logic [2:0] bit_sel, input logic [7:0] di_value);
    begin
        logic [7:0] mask;
        logic [7:0] expected_U;
        
        // Compute expected mask and result
        mask = 8'b00000001 << bit_sel;
        if (set)
            expected_U = di_value | mask;
        else
            expected_U = di_value & ~mask;
        
        // Set up ALU operation
        ALU_Op = {8'h00, set, bit_sel}; // ALU_Op[3] = set, ALU_Op[2:0] = bit_sel
        DI = di_value;
        CE = 1;
        WE_PSW = 0;
        
        // Wait for operation to complete
        @(posedge Clk);
        #1;
        
        // Check DO equals expected_U
        if (DO !== expected_U) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO mismatch for set=%0d bit=%0d DI=%02h: expected %02h, got %02h", 
                   set, bit_sel, di_value, expected_U, DO); end
        end
        
        // Check g output (bit test result)
        expected_g = di_value[bit_sel];
        if (g !== expected_g) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] g mismatch for set=%0d bit=%0d DI=%02h: expected %0b, got %0b", 
                   set, bit_sel, di_value, expected_g, g); end
        end
        
        // Check Z_Tst (zero test on DO)
        if (Z_Tst !== (expected_U == 8'h00)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Z_Tst mismatch for set=%0d bit=%0d DI=%02h: expected %0b, got %0b", 
                   set, bit_sel, di_value, (expected_U == 8'h00), Z_Tst); end
        end
    end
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
    
    // Test all bit masks (set operation)
    // Test bit0_mask
    test_bit_manip(1, 3'd0, 8'h00);
    test_bit_manip(1, 3'd0, 8'hFF);
    test_bit_manip(1, 3'd0, 8'h55);
    
    // Test bit1_mask
    test_bit_manip(1, 3'd1, 8'h00);
    test_bit_manip(1, 3'd1, 8'hFF);
    test_bit_manip(1, 3'd1, 8'hAA);
    
    // Test bit2_mask
    test_bit_manip(1, 3'd2, 8'h00);
    test_bit_manip(1, 3'd2, 8'hFF);
    test_bit_manip(1, 3'd2, 8'h33);
    
    // Test bit3_mask
    test_bit_manip(1, 3'd3, 8'h00);
    test_bit_manip(1, 3'd3, 8'hFF);
    test_bit_manip(1, 3'd3, 8'h0F);
    
    // Test bit4_mask
    test_bit_manip(1, 3'd4, 8'h00);
    test_bit_manip(1, 3'd4, 8'hFF);
    test_bit_manip(1, 3'd4, 8'hF0);
    
    // Test bit5_mask
    test_bit_manip(1, 3'd5, 8'h00);
    test_bit_manip(1, 3'd5, 8'hFF);
    test_bit_manip(1, 3'd5, 8'h0F);
    
    // Test bit6_mask
    test_bit_manip(1, 3'd6, 8'h00);
    test_bit_manip(1, 3'd6, 8'hFF);
    test_bit_manip(1, 3'd6, 8'hAA);
    
    // Test bit7_mask
    test_bit_manip(1, 3'd7, 8'h00);
    test_bit_manip(1, 3'd7, 8'hFF);
    test_bit_manip(1, 3'd7, 8'h55);
    
    // Test clear operation (set = 0)
    // Test bit0_mask clear
    test_bit_manip(0, 3'd0, 8'h00);
    test_bit_manip(0, 3'd0, 8'hFF);
    test_bit_manip(0, 3'd0, 8'h55);
    
    // Test bit1_mask clear
    test_bit_manip(0, 3'd1, 8'h00);
    test_bit_manip(0, 3'd1, 8'hFF);
    test_bit_manip(0, 3'd1, 8'hAA);
    
    // Test bit2_mask clear
    test_bit_manip(0, 3'd2, 8'h00);
    test_bit_manip(0, 3'd2, 8'hFF);
    test_bit_manip(0, 3'd2, 8'h33);
    
    // Test bit3_mask clear
    test_bit_manip(0, 3'd3, 8'h00);
    test_bit_manip(0, 3'd3, 8'hFF);
    test_bit_manip(0, 3'd3, 8'h0F);
    
    // Test bit4_mask clear
    test_bit_manip(0, 3'd4, 8'h00);
    test_bit_manip(0, 3'd4, 8'hFF);
    test_bit_manip(0, 3'd4, 8'hF0);
    
    // Test bit5_mask clear
    test_bit_manip(0, 3'd5, 8'h00);
    test_bit_manip(0, 3'd5, 8'hFF);
    test_bit_manip(0, 3'd5, 8'h0F);
    
    // Test bit6_mask clear
    test_bit_manip(0, 3'd6, 8'h00);
    test_bit_manip(0, 3'd6, 8'hFF);
    test_bit_manip(0, 3'd6, 8'hAA);
    
    // Test bit7_mask clear
    test_bit_manip(0, 3'd7, 8'h00);
    test_bit_manip(0, 3'd7, 8'hFF);
    test_bit_manip(0, 3'd7, 8'h55);
    
    // Additional edge cases
    // Test with all bits set
    test_bit_manip(1, 3'd0, 8'hFF);
    test_bit_manip(0, 3'd0, 8'hFF);
    
    // Test with alternating patterns
    test_bit_manip(1, 3'd1, 8'hAA);
    test_bit_manip(0, 3'd1, 8'hAA);
    
    // Test with random patterns
    test_bit_manip(1, 3'd5, 8'h3C);
    test_bit_manip(0, 3'd5, 8'h3C);
    
    // Disable CE and verify no change
    CE = 0;
    ALU_Op = {8'h00, 1'b1, 3'd0};
    DI = 8'h00;
    @(posedge Clk);
    #1;
    if (DO !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO changed when CE=0"); end
    end
    
    $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

endmodule

// ===== Requirement Group: REQ_ALU_BIT_TEST =====
module tb_REQ_ALU_BIT_TEST;
    reg __req_done = 1'b0;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch: expected %b, got %b (bit=%0d, set=%0b, tst=%0b)", 
                   expected_g, g, bit_num, set, tst_en); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch (absent bit): expected %b, got %b (bit=%0d, set=%0b, tst=%0b)", 
                   expected_g, g, bit_num, set, tst_en); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch with all bits set"); end
        end
        
        // Test with all bits clear
        DI = 8'h00;
        ALU_Op = 12'h080; // Tst=1, Set=1, bit=0
        @(posedge Clk);
        #1;
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch with all bits clear"); end
        end
        
        // Test clear with all bits set
        DI = 8'hFF;
        ALU_Op = 12'h040; // Tst=1, Set=0, bit=0
        @(posedge Clk);
        #1;
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch clear test with all bits set"); end
        end
        
        // Test clear with all bits clear
        DI = 8'h00;
        ALU_Op = 12'h040; // Tst=1, Set=0, bit=0
        @(posedge Clk);
        #1;
        if (g !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch clear test with all bits clear"); end
        end
        
        // Test no_test with various DI values
        for (int i = 0; i < 8; i++) begin
            DI = 8'h01 << i;
            ALU_Op = 12'h000; // Tst=0
            @(posedge Clk);
            #1;
            if (g !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g should be 0 when Tst=0 (DI=%02h)", DI); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g changed when CE=0"); end
        end
        
        $display("PASS: [REQ_ALU_BIT_TEST]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_OUTPUT_SELECTION =====
module tb_REQ_ALU_OUTPUT_SELECTION;
    reg __req_done = 1'b0;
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
            @(posedge Clk);
            #1;
            Rst = 0;
        end
    endtask
    
    // Task to apply stimulus and wait for output
    task apply_stimulus(input [11:0] op, input [7:0] di, input [7:0] ki, input ce, input we_psw);
        begin
            @(negedge Clk);
            ALU_Op = op;
            DI = di;
            KI = ki;
            CE = ce;
            WE_PSW = we_psw;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 1: Reset clears DO
    task test_reset_active();
        begin
            apply_reset();
            if (DO !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Reset did not clear DO. Expected 0x00, got 0x%02h", DO); end
            end
            $display("  Reset test passed");
        end
    endtask
    
    // Test 2: Output addition result (D_Sel = 2'b00)
    task test_output_addition();
        begin
            // Setup: A = KI, B = W, addition operation
            // ALU_Op[7:6] = 00 for X output
            // Need to set W first via a write operation
            apply_reset();
            
            // Write W = 0x05 using a logical operation that writes W
            // Use AND operation with W write enable (ALU_Op[11:8] = 4'b0001 for AND)
            // ALU_Op = 12'b0001_00_00_00 (AND, D_Sel=00, no special flags)
            apply_stimulus(12'b0001_00_00_00, 8'h00, 8'h05, 1'b1, 1'b0);
            if (W !== 8'h05) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Failed to setup W=0x05. Got 0x%02h", W); end
            end
            
            // Now perform addition: A = KI = 0x03, B = W = 0x05, result = 0x08
            // ALU_Op[11:8] = 4'b0010 for ADD, D_Sel = 00
            apply_stimulus(12'b0010_00_00_00, 8'h00, 8'h03, 1'b1, 1'b0);
            if (DO !== 8'h08) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Addition output mismatch. Expected 0x08, got 0x%02h", DO); end
            end
            $display("  Addition output test passed");
        end
    endtask
    
    // Test 3: Output logical result (D_Sel = 2'b01)
    task test_output_logical();
        begin
            apply_reset();
            
            // Setup W = 0x0F
            apply_stimulus(12'b0001_00_00_00, 8'h00, 8'h0F, 1'b1, 1'b0);
            if (W !== 8'h0F) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Failed to setup W=0x0F. Got 0x%02h", W); end
            end
            
            // Perform AND: A = KI = 0x33, B = W = 0x0F, result = 0x03
            // ALU_Op[11:8] = 4'b0001 (AND), D_Sel = 01
            apply_stimulus(12'b0001_01_00_00, 8'h00, 8'h33, 1'b1, 1'b0);
            if (DO !== 8'h03) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Logical output mismatch. Expected 0x03, got 0x%02h", DO); end
            end
            $display("  Logical output test passed");
        end
    endtask
    
    // Test 4: Output shift result (D_Sel = 2'b10)
    task test_output_shift();
        begin
            apply_reset();
            
            // Setup W = 0x01
            apply_stimulus(12'b0001_00_00_00, 8'h00, 8'h01, 1'b1, 1'b0);
            if (W !== 8'h01) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Failed to setup W=0x01. Got 0x%02h", W); end
            end
            
            // Perform shift left: A = KI = 0x00, B = W = 0x01, result = 0x02
            // ALU_Op[11:8] = 4'b0100 (shift), D_Sel = 10, S_Dir = 0 (left)
            apply_stimulus(12'b0100_10_00_00, 8'h00, 8'h00, 1'b1, 1'b0);
            if (DO !== 8'h02) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Shift output mismatch. Expected 0x02, got 0x%02h", DO); end
            end
            $display("  Shift output test passed");
        end
    endtask
    
    // Test 5: Output bit manipulation result (D_Sel = 2'b11)
    task test_output_bit_manip();
        begin
            apply_reset();
            
            // Setup DI = 0x00, set bit 3
            // ALU_Op[11:8] = 4'b1000 (bit set), D_Sel = 11, Bit = 3
            apply_stimulus(12'b1000_11_00_11, 8'h00, 8'h00, 1'b1, 1'b0);
            if (DO !== 8'h08) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Bit manipulation output mismatch. Expected 0x08, got 0x%02h", DO); end
            end
            $display("  Bit manipulation output test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_ALU_OUTPUT_SELECTION tests...");
        
        test_reset_active();
        test_output_addition();
        test_output_logical();
        test_output_shift();
        test_output_bit_manip();
        
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_W_REGISTER_UPDATE =====
module tb_REQ_ALU_W_REGISTER_UPDATE;
    reg __req_done = 1'b0;

// DUT signals
logic Rst, Clk, CE, WE_PSW;
logic [11:0] ALU_Op;
logic [7:0] DI, KI;
logic [7:0] DO;
logic Z_Tst, g;
logic [7:0] W;
logic Z, DC, C;

// Testbench control
logic [7:0] expected_W;
int test_count = 0;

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

// Task to apply stimulus and check W
task apply_and_check(
    input logic rst_val,
    input logic ce_val,
    input logic [11:0] alu_op,
    input logic [7:0] di_val,
    input logic [7:0] ki_val,
    input logic [7:0] expected_w,
    input string test_name
);
begin
    // Drive inputs away from clock edge
    @(negedge Clk);
    Rst = rst_val;
    CE = ce_val;
    ALU_Op = alu_op;
    DI = di_val;
    KI = ki_val;
    WE_PSW = 0; // Not testing PSW flags
    
    // Wait for clock edge
    @(posedge Clk);
    #1; // Sample after edge
    
    // Check W
    if (W !== expected_w) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s: W = %02h, expected %02h", test_name, W, expected_w); end
    end
    
    test_count++;
end
endtask

// Task to reset the DUT
task reset_dut;
begin
    @(negedge Clk);
    Rst = 1;
    CE = 0;
    ALU_Op = 12'h000;
    DI = 8'h00;
    KI = 8'h00;
    WE_PSW = 0;
    @(posedge Clk);
    #1;
    Rst = 0;
    expected_W = 8'h00;
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_active: W = %02h, expected 00", W); end
    end
    test_count++;
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    Rst = 0;
    CE = 0;
    ALU_Op = 12'h000;
    DI = 8'h00;
    KI = 8'h00;
    WE_PSW = 0;
    expected_W = 8'h00;
    
    // Wait for initial stabilization
    #20;
    
    // Test 1: Reset clears W
    reset_dut();
    $display("Test 1 (reset_active) passed");
    
    // Test 2: Write enabled - W updates to DO
    // Use ALU_Op with WE_W bit (bit 9) set, e.g., ADDWF operation
    // ALU_Op[9] = 1, operation = ADD (0x200)
    // Set DI to known value, KI to another, W should get result
    // For simplicity, use operation that passes DI through (e.g., MOVWF style)
    // ALU_Op = 12'h200 (WE_W=1, operation=ADD)
    // With A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0, C_In=0
    // Result = KI + W + 0
    // Set KI=0x05, W=0x00 -> DO=0x05
    expected_W = 8'h00;
    apply_and_check(0, 1, 12'h200, 8'h00, 8'h05, 8'h05, "write_enabled");
    expected_W = 8'h05;
    $display("Test 2 (write_enabled) passed");
    
    // Test 3: Write disabled - W retains value
    // ALU_Op[9] = 0, operation = ADD
    // Even though DO changes, W should not update
    apply_and_check(0, 1, 12'h000, 8'h00, 8'h0A, expected_W, "write_disabled");
    $display("Test 3 (write_disabled) passed");
    
    // Test 4: Clock disabled (CE=0) - W retains value
    // Even with WE_W=1, CE=0 means no update
    apply_and_check(0, 0, 12'h200, 8'h00, 8'h0F, expected_W, "clock_disabled");
    $display("Test 4 (clock_disabled) passed");
    
    // Test 5: Write enabled again to verify W can still update
    expected_W = 8'h05;
    apply_and_check(0, 1, 12'h200, 8'h00, 8'h07, 8'h07, "write_enabled_again");
    expected_W = 8'h07;
    $display("Test 5 (write_enabled_again) passed");
    
    // Test 6: Reset during operation clears W
    @(negedge Clk);
    Rst = 1;
    CE = 1;
    ALU_Op = 12'h200;
    DI = 8'h00;
    KI = 8'h55;
    @(posedge Clk);
    #1;
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_during_op: W = %02h, expected 00", W); end
    end
    test_count++;
    Rst = 0;
    expected_W = 8'h00;
    $display("Test 6 (reset_during_op) passed");
    
    // Test 7: CE low with WE_W high - W retains
    apply_and_check(0, 0, 12'h200, 8'h00, 8'h33, expected_W, "ce_low_we_high");
    $display("Test 7 (ce_low_we_high) passed");
    
    // Test 8: CE high with WE_W low - W retains
    apply_and_check(0, 1, 12'h000, 8'h00, 8'h44, expected_W, "ce_high_we_low");
    $display("Test 8 (ce_high_we_low) passed");
    
    // Test 9: Multiple writes in sequence
    expected_W = 8'h00;
    apply_and_check(0, 1, 12'h200, 8'h00, 8'h11, 8'h11, "seq_write_1");
    expected_W = 8'h11;
    apply_and_check(0, 1, 12'h200, 8'h00, 8'h22, 8'h22, "seq_write_2");
    expected_W = 8'h22;
    apply_and_check(0, 1, 12'h200, 8'h00, 8'h33, 8'h33, "seq_write_3");
    expected_W = 8'h33;
    $display("Test 9 (sequential_writes) passed");
    
    // Test 10: Reset after sequence
    reset_dut();
    $display("Test 10 (reset_after_sequence) passed");
    
    // All tests passed
    $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #10000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Testbench timeout"); end
end

endmodule

// ===== Requirement Group: REQ_ALU_ZERO_FLAG =====
module tb_REQ_ALU_ZERO_FLAG;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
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
    
    // Test control
    int test_count = 0;
    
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
    
    // Task to set Z via Z_Sel (ALU_Op[5] = 1)
    task set_z_sel(input logic [7:0] do_value);
        // Set DO to desired value via operation
        ALU_Op = 12'b000000_100000; // Z_Sel=1, other controls minimal
        CE = 1;
        WE_PSW = 0;
        DI = do_value;
        KI = 8'h00;
        // Need to set DO through some operation - use simple pass-through
        // For simplicity, we'll directly manipulate DO via a known operation
        // Use ALU_Op that sets DO = DI (e.g., MOVF or similar)
        // Since we don't know exact opcode, we'll use a generic approach
        // Set DO through the DUT by using an operation that outputs DI
        // For this test, we'll assume ALU_Op[11:8]=4'h0 gives DO=DI
        ALU_Op = 12'h000; // Assume this sets DO = DI
        @(posedge Clk);
        #1;
        // Now set Z_Sel and update Z
        ALU_Op = 12'b000000_100000; // Z_Sel=1
        @(posedge Clk);
        #1;
    endtask
    
    // Task to set Z via WE_PSW (Z = DO[2])
    task set_z_psw(input logic [7:0] do_value);
        // Set DO to desired value
        ALU_Op = 12'h000; // Assume DO = DI
        CE = 1;
        WE_PSW = 0;
        DI = do_value;
        @(posedge Clk);
        #1;
        // Now set Z via WE_PSW
        ALU_Op = 12'b000000_000000; // Z_Sel=0
        WE_PSW = 1;
        @(posedge Clk);
        #1;
        WE_PSW = 0;
    endtask
    
    // Test 1: reset_active
    task test_reset_active();
        apply_reset();
        if (Z !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not cleared after reset"); end
        end
        test_count++;
    endtask
    
    // Test 2: psw_write_enabled
    task test_psw_write_enabled();
        apply_reset();
        // Set DO[2] = 1
        set_z_psw(8'h04);
        if (Z !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to DO[2]=1 when WE_PSW=1"); end
        end
        // Set DO[2] = 0
        set_z_psw(8'h00);
        if (Z !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to DO[2]=0 when WE_PSW=1"); end
        end
        test_count++;
    endtask
    
    // Test 3: psw_write_disabled
    task test_psw_write_disabled();
        apply_reset();
        // Set Z to known value first
        set_z_psw(8'h04); // Z = 1
        // Now disable WE_PSW and try to change Z
        ALU_Op = 12'h000;
        CE = 1;
        WE_PSW = 0;
        DI = 8'h00; // DO[2] = 0
        @(posedge Clk);
        #1;
        if (Z !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z changed when WE_PSW=0"); end
        end
        test_count++;
    endtask
    
    // Test 4: clock_disabled
    task test_clock_disabled();
        apply_reset();
        // Set Z to known value
        set_z_psw(8'h04); // Z = 1
        // Disable clock enable
        CE = 0;
        WE_PSW = 1;
        ALU_Op = 12'b000000_100000; // Z_Sel=1
        DI = 8'h00; // Would set Z=0 if enabled
        @(posedge Clk);
        #1;
        if (Z !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z changed when CE=0"); end
        end
        test_count++;
    endtask
    
    // Test 5: zero_test_zero_result
    task test_zero_test_zero_result();
        apply_reset();
        // Set DO = 0
        set_z_sel(8'h00);
        // Now check Z_Tst and Z update
        ALU_Op = 12'b000000_100000; // Z_Sel=1
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        if (Z_Tst !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Tst not 1 for zero result"); end
        end
        if (Z !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to 1 when Z_Tst=1"); end
        end
        test_count++;
    endtask
    
    // Test 6: zero_test_nonzero_result
    task test_zero_test_nonzero_result();
        apply_reset();
        // Set DO = 1
        set_z_sel(8'h01);
        // Now check Z_Tst and Z update
        ALU_Op = 12'b000000_100000; // Z_Sel=1
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        if (Z_Tst !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Tst not 0 for nonzero result"); end
        end
        if (Z !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to 0 when Z_Tst=0"); end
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
        
        // Run tests
        test_reset_active();
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        test_zero_test_zero_result();
        test_zero_test_nonzero_result();
        
        // All tests passed
        $display("PASS: [REQ_ALU_ZERO_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_DIGIT_CARRY_FLAG =====
module tb_REQ_ALU_DIGIT_CARRY_FLAG;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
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
    
    // Testbench control
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Test 1: Reset active
        @(negedge Clk);
        Rst = 1;
        @(posedge Clk);
        #1;
        if (DC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Reset did not clear DC"); end
        Rst = 0;
        
        // Test 2: Digit carry selected (DC_Sel = ALU_Op[5] & ALU_Op[4])
        // Setup: CE=1, DC_Sel=1, WE_PSW=0
        // Need to set C3 via addition operation
        // Use ALU_Op to select addition with carry-in
        @(negedge Clk);
        CE = 1;
        WE_PSW = 0;
        // Set ALU_Op[5:4] = 2'b11 for DC_Sel
        // Use addition operation (e.g., ALU_Op[3:0] = 4'b0001 for ADD)
        ALU_Op = 12'b0000_0011_0001; // DC_Sel=1, ADD operation
        DI = 8'h0F; // Lower nibble = 0xF
        KI = 8'h01; // Add 1 to lower nibble -> carry from bit 3
        @(posedge Clk);
        #1;
        // Expected DC = C3 = 1 (0xF + 1 = 0x10, carry from bit 3)
        if (DC !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC_Sel case: DC not set to C3"); end
        
        // Test 3: PSW write enabled (DC_Sel=0, WE_PSW=1)
        // DC should be set to DO[1]
        @(negedge Clk);
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'b0000_0000_0010; // DC_Sel=0, operation that sets DO[1]
        DI = 8'h02; // DO[1] = 1
        KI = 8'h00;
        @(posedge Clk);
        #1;
        if (DC !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] WE_PSW case: DC not set to DO[1]"); end
        
        // Test 4: PSW write disabled (DC_Sel=0, WE_PSW=0)
        // DC should retain its value
        @(negedge Clk);
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'b0000_0000_0010; // DC_Sel=0
        DI = 8'h00; // DO[1] = 0, but should not affect DC
        KI = 8'h00;
        @(posedge Clk);
        #1;
        if (DC !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] WE_PSW disabled: DC changed"); end
        
        // Test 5: Clock disabled (CE=0)
        // DC should retain its value
        @(negedge Clk);
        CE = 0;
        WE_PSW = 1;
        ALU_Op = 12'b0000_0011_0001; // DC_Sel=1
        DI = 8'h0F;
        KI = 8'h01;
        @(posedge Clk);
        #1;
        if (DC !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] CE=0: DC changed"); end
        
        // Additional check: DC_Sel=0, WE_PSW=1, DO[1]=0
        @(negedge Clk);
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'b0000_0000_0010;
        DI = 8'h00; // DO[1] = 0
        KI = 8'h00;
        @(posedge Clk);
        #1;
        if (DC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] WE_PSW case: DC not cleared when DO[1]=0"); end
        
        // Test: DC_Sel=1, C3=0
        @(negedge Clk);
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'b0000_0011_0001;
        DI = 8'h01; // Lower nibble = 1
        KI = 8'h01; // 1+1 = 2, no carry
        @(posedge Clk);
        #1;
        if (DC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC_Sel case: DC not cleared when C3=0"); end
        
        // Test: Reset clears DC even when CE=1
        @(negedge Clk);
        Rst = 1;
        CE = 1;
        @(posedge Clk);
        #1;
        if (DC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Reset with CE=1 did not clear DC"); end
        Rst = 0;
        
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected changes
    always @(posedge Clk) begin
        if (!Rst && CE) begin
            // Additional checks can be added here if needed
        end
    end
    
endmodule

// ===== Requirement Group: REQ_ALU_CARRY_FLAG =====
module tb_REQ_ALU_CARRY_FLAG;
    reg __req_done = 1'b0;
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
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply stimulus and check
    task apply_and_check(
        input logic rst_val,
        input logic ce_val,
        input logic we_psw_val,
        input logic [11:0] alu_op_val,
        input logic [7:0] di_val,
        input logic [7:0] ki_val,
        input logic expected_c,
        input string test_name
    );
        begin
            @(negedge Clk);
            Rst = rst_val;
            CE = ce_val;
            WE_PSW = we_psw_val;
            ALU_Op = alu_op_val;
            DI = di_val;
            KI = ki_val;
            @(posedge Clk);
            #1;
            if (C !== expected_c) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] %s: Expected C=%b, got C=%b", test_name, expected_c, C); end
            end
        end
    endtask
    
    // Task to initialize DUT
    task initialize_dut;
        begin
            Rst = 1;
            CE = 0;
            WE_PSW = 0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            @(negedge Clk);
            @(posedge Clk);
            #1;
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        initialize_dut();
        
        // Test 1: reset_active - Reset clears C
        apply_and_check(1, 0, 0, 12'h000, 8'h00, 8'h00, 0, "reset_active");
        
        // Test 2: carry_from_addition - Addition with carry out
        // Set C to 1 first via addition, then test reset
        // ALU_Op for addition: need to set C_Sel (bit 5) and appropriate op
        // For addition, C_Sel=1, ALU_Op[11:6] selects operation
        // Let's use ALU_Op = 12'b000001_000000 (C_Sel=1, addition)
        // A = DI, B = W (initially 0), so DI + 0 + C_in
        // Set DI = 0xFF, W = 0x01 to get carry
        // First set W to 1
        apply_and_check(0, 1, 0, 12'b000001_000000, 8'h00, 8'h01, 0, "setup_w");
        // Now add 0xFF + 0x01 = 0x100, carry out
        apply_and_check(0, 1, 0, 12'b000001_000000, 8'hFF, 8'h00, 1, "carry_from_addition");
        
        // Test 3: psw_write_enabled - WE_PSW loads DO[0] when C_Sel=0
        // Set DO[0]=1 via some operation, then load C from DO[0]
        // First set DO[0]=1 using bit set operation
        // ALU_Op for bit set: bit 0 set, C_Sel=0
        // Use ALU_Op = 12'b000000_000001 (bit set bit 0, C_Sel=0)
        apply_and_check(0, 1, 0, 12'b000000_000001, 8'h00, 8'h00, 0, "setup_do0");
        // Now load C from DO[0] with WE_PSW=1
        apply_and_check(0, 1, 1, 12'b000000_000000, 8'h00, 8'h00, 1, "psw_write_enabled");
        
        // Test 4: psw_write_disabled - C holds when WE_PSW=0 and C_Sel=0
        // C should remain 1 from previous test
        apply_and_check(0, 1, 0, 12'b000000_000000, 8'h00, 8'h00, 1, "psw_write_disabled");
        
        // Test 5: clock_disabled - C holds when CE=0
        // Set C to 0 first
        apply_and_check(0, 1, 1, 12'b000000_000000, 8'h00, 8'h00, 0, "clear_c");
        // Now with CE=0, C should hold
        apply_and_check(0, 0, 1, 12'b000000_000000, 8'h00, 8'h00, 0, "clock_disabled");
        
        // Test 6: carry_from_shift_right - S_Dir=0 selects A[0]
        // Shift right: S_Dir=0, C_Sel=1, shift operation
        // ALU_Op for shift right: S_Dir=0 (bit 4), C_Sel=1 (bit 5)
        // Set A[0]=1 via DI
        apply_and_check(0, 1, 0, 12'b000011_000000, 8'h01, 8'h00, 1, "carry_from_shift_right");
        
        // Test 7: carry_from_shift_left - S_Dir=1 selects A[7]
        // Shift left: S_Dir=1 (bit 4), C_Sel=1 (bit 5)
        // Set A[7]=1 via DI
        apply_and_check(0, 1, 0, 12'b000011_010000, 8'h80, 8'h00, 1, "carry_from_shift_left");
        
        // Additional check: shift right with A[0]=0
        apply_and_check(0, 1, 0, 12'b000011_000000, 8'h00, 8'h00, 0, "shift_right_zero");
        
        // Additional check: shift left with A[7]=0
        apply_and_check(0, 1, 0, 12'b000011_010000, 8'h00, 8'h00, 0, "shift_left_zero");
        
        // Final reset check
        apply_and_check(1, 0, 0, 12'h000, 8'h00, 8'h00, 0, "final_reset");
        
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module p16c5x_alu_combined_tb;
    tb_REQ_ALU_OPERAND_SELECTION u_REQ_ALU_OPERAND_SELECTION();
    tb_REQ_ALU_LOGICAL_OPERATIONS u_REQ_ALU_LOGICAL_OPERATIONS();
    tb_REQ_ALU_SHIFT_ROTATE u_REQ_ALU_SHIFT_ROTATE();
    tb_REQ_ALU_BIT_MANIPULATION u_REQ_ALU_BIT_MANIPULATION();
    tb_REQ_ALU_BIT_TEST u_REQ_ALU_BIT_TEST();
    tb_REQ_ALU_OUTPUT_SELECTION u_REQ_ALU_OUTPUT_SELECTION();
    tb_REQ_ALU_W_REGISTER_UPDATE u_REQ_ALU_W_REGISTER_UPDATE();
    tb_REQ_ALU_ZERO_FLAG u_REQ_ALU_ZERO_FLAG();
    tb_REQ_ALU_DIGIT_CARRY_FLAG u_REQ_ALU_DIGIT_CARRY_FLAG();
    tb_REQ_ALU_CARRY_FLAG u_REQ_ALU_CARRY_FLAG();

    initial begin
        wait (u_REQ_ALU_OPERAND_SELECTION.__req_done && u_REQ_ALU_LOGICAL_OPERATIONS.__req_done && u_REQ_ALU_SHIFT_ROTATE.__req_done && u_REQ_ALU_BIT_MANIPULATION.__req_done && u_REQ_ALU_BIT_TEST.__req_done && u_REQ_ALU_OUTPUT_SELECTION.__req_done && u_REQ_ALU_W_REGISTER_UPDATE.__req_done && u_REQ_ALU_ZERO_FLAG.__req_done && u_REQ_ALU_DIGIT_CARRY_FLAG.__req_done && u_REQ_ALU_CARRY_FLAG.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
