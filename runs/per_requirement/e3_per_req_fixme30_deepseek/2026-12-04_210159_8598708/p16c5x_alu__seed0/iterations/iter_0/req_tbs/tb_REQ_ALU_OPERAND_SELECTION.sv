`timescale 1ns/1ps

module tb_REQ_ALU_OPERAND_SELECTION;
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
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] %s: DO mismatch. Expected %02h, got %02h", scenario, exp_DO, DO);
            end
            if (W !== exp_W) begin
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] %s: W mismatch. Expected %02h, got %02h", scenario, exp_W, W);
            end
            if (Z !== exp_Z) begin
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] %s: Z mismatch. Expected %0b, got %0b", scenario, exp_Z, Z);
            end
            if (DC !== exp_DC) begin
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] %s: DC mismatch. Expected %0b, got %0b", scenario, exp_DC, DC);
            end
            if (C !== exp_C) begin
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] %s: C mismatch. Expected %0b, got %0b", scenario, exp_C, C);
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
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Z_Tst mismatch. Expected 1, got %0b", Z_Tst);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 0)
        do_operation(12'h003, 8'h01, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 1)
        do_operation(12'h003, 8'h02, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 2)
        do_operation(12'h003, 8'h04, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 3)
        do_operation(12'h003, 8'h08, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 4)
        do_operation(12'h003, 8'h10, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 5)
        do_operation(12'h003, 8'h20, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 6)
        do_operation(12'h003, 8'h40, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 7)
        do_operation(12'h003, 8'h80, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 1, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 0, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 1, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 2, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 3, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 4, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 5, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 6, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g);
        end

        // Test g output with a bit test operation (opcode 0x003, bit 7, DI=0)
        do_operation(12'h003, 8'h00, 8'h00, 1'b1, 1'b0);
        if (g !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] g mismatch. Expected 0, got %0b", g);
        end

        // Test Z_Tst with non-zero DO
        do_operation(12'h001, 8'h00, 8'h01, 1'b1, 1'b1);
        if (Z_Tst !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Z_Tst mismatch. Expected 0, got %0b", Z_Tst);
        end

        // Test Z_Tst with zero DO
        do_operation(12'h001, 8'h00, 8'h00, 1'b1, 1'b1);
        if (Z_Tst !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Z_Tst mismatch. Expected 1, got %0b", Z_Tst);
        end

        // Test CE=0 (no operation)
        do_operation(12'h001, 8'h00, 8'h05, 1'b0, 1'b1);
        // W should remain 0 from previous operation
        if (W !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] CE=0: W should not update. Expected 00, got %02h", W);
        end

        // Test WE_PSW=0 (flags not updated)
        do_operation(12'h001, 8'h00, 8'h05, 1'b1, 1'b0);
        // W should update, but flags should not
        if (W !== 8'h05) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] WE_PSW=0: W should update. Expected 05, got %02h", W);
        end
        // Flags should remain from previous operation (Z=1, DC=0, C=0)
        if (Z !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] WE_PSW=0: Z should not update. Expected 1, got %0b", Z);
        end
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] WE_PSW=0: DC should not update. Expected 0, got %0b", DC);
        end
        if (C !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] WE_PSW=0: C should not update. Expected 0, got %0b", C);
        end

        // Test reset behavior
        apply_reset();
        if (W !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Reset: W should be 0. Got %02h", W);
        end
        if (Z !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Reset: Z should be 0. Got %0b", Z);
        end
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Reset: DC should be 0. Got %0b", DC);
        end
        if (C !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Reset: C should be 0. Got %0b", C);
        end

        // All tests passed
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        $finish;
    end

endmodule
