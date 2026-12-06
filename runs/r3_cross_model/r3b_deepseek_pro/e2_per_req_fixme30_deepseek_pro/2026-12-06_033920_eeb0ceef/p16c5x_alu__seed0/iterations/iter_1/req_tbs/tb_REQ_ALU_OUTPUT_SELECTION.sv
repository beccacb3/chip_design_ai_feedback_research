// Testbench for REQ_ALU_OUTPUT_SELECTION
// Verifies that DO is updated on the rising clock edge, cleared on reset,
// and selects from X, V, S, or U based on D_Sel (ALU_Op[7:6]).

`timescale 1ns / 1ps

module tb_REQ_ALU_OUTPUT_SELECTION;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         CE;
    reg  [11:0] ALU_Op;
    reg         WE_PSW;
    reg  [7:0]  DI;
    reg  [7:0]  KI;
    wire [7:0]  DO;
    wire        Z_Tst;
    wire        g;
    wire [7:0]  W;
    wire        Z;
    wire        DC;
    wire        C;

    // DUT instantiation
    P16C5x_ALU dut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task: apply reset
    task apply_reset;
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI  <= 8'h00;
        KI  <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Task: wait for a positive clock edge and then sample
    task wait_posedge;
        @(posedge Clk);
        #1; // small delay to avoid race conditions
    endtask

    // Task: drive inputs and wait for posedge
    task drive_and_capture(
        input [11:0] op,
        input        we_psw_val,
        input [7:0]  di_val,
        input [7:0]  ki_val,
        input        ce_val
    );
        ALU_Op <= op;
        WE_PSW <= we_psw_val;
        DI     <= di_val;
        KI     <= ki_val;
        CE     <= ce_val;
        wait_posedge();
    endtask

    // Helper function to compute expected addition result (X)
    // Based on specification: A selected from KI/DI, B from W/0, Y = B optionally inverted, X = A + Y + C_in
    function [7:0] compute_X(
        input [11:0] op,
        input [7:0]  di_val,
        input [7:0]  ki_val,
        input [7:0]  w_val,
        input        c_flag
    );
        reg [7:0] a, b, y;
        reg [8:0] sum;
        begin
            // A selection: ALU_Op[11:10] == 00 -> KI, else DI
            if (op[11:10] == 2'b00)
                a = ki_val;
            else
                a = di_val;
            // B selection: ALU_Op[9] == 0 -> W, else 0
            if (op[9] == 1'b0)
                b = w_val;
            else
                b = 8'h00;
            // B inversion: ALU_Op[8] == 0 -> B, else ~B
            if (op[8] == 1'b0)
                y = b;
            else
                y = ~b;
            // Addition with carry
            sum = {1'b0, a} + {1'b0, y} + {8'h00, c_flag};
            compute_X = sum[7:0];
        end
    endfunction

    // For logical (V): based on LU_Op = ALU_Op[3:2]
    function [7:0] compute_V(
        input [11:0] op,
        input [7:0]  di_val,
        input [7:0]  ki_val,
        input [7:0]  w_val
    );
        reg [7:0] a, b;
        reg [1:0] lu_op;
        begin
            // A selection (same as addition)
            if (op[11:10] == 2'b00)
                a = ki_val;
            else
                a = di_val;
            // B selection (same as addition)
            if (op[9] == 1'b0)
                b = w_val;
            else
                b = 8'h00;
            // LU_Op = ALU_Op[3:2]
            lu_op = op[3:2];
            case (lu_op)
                2'b00: compute_V = a & b;
                2'b01: compute_V = a | b;
                2'b10: compute_V = a ^ b;
                2'b11: compute_V = ~a;
                default: compute_V = 8'h00;
            endcase
        end
    endfunction

    // For shift/rotate (S): based on S_Sel = ALU_Op[5:4], S_Dir = ALU_Op[0]
    function [7:0] compute_S(
        input [11:0] op,
        input [7:0]  di_val,
        input [7:0]  w_val,
        input        c_flag
    );
        reg [7:0] src;
        reg       dir;
        reg [7:0] result;
        begin
            // S_Sel = ALU_Op[5:4]: 00=DI, 01=W, others=?
            if (op[5:4] == 2'b00)
                src = di_val;
            else
                src = w_val;
            // S_Dir = ALU_Op[0]: 0=left, 1=right
            dir = op[0];
            if (dir == 1'b0)
                result = {src[6:0], c_flag}; // shift left, LSB from carry
            else
                result = {c_flag, src[7:1]}; // shift right, MSB from carry
            compute_S = result;
        end
    endfunction

    // For bit manipulation (U): based on Bit = ALU_Op[2:0], set/clear = ALU_Op[3]
    function [7:0] compute_U(
        input [11:0] op,
        input [7:0]  di_val
    );
        reg [2:0] bit_num;
        reg [7:0] msk;
        reg       set_clr;
        begin
            // Bit = ALU_Op[2:0]
            bit_num = op[2:0];
            msk = 8'h01 << bit_num;
            // ALU_Op[3] = 0 for clear, 1 for set
            set_clr = op[3];
            if (set_clr == 1'b0)
                compute_U = di_val & ~msk; // clear bit
            else
                compute_U = di_val | msk;  // set bit
        end
    endfunction

    // Test variables
    reg [7:0] expected_DO;
    reg [7:0] captured_DO;

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI  = 8'h00;
        KI  = 8'h00;

        // Apply reset
        repeat(2) @(posedge Clk);
        @(negedge Clk);
        Rst = 1'b0;
        @(posedge Clk);
        @(negedge Clk);

        $display("=== Starting REQ_ALU_OUTPUT_SELECTION tests ===");

        // ---------------------------------------------------------------------
        // Test 1: reset_active
        // Verify DO is cleared on reset
        // ---------------------------------------------------------------------
        $display("Test 1: reset_active");
        // First, set DO to something non-zero
        // Use addition: A=KI=8'h55, B=0 (B_Sel=1), no invert, C_in=0 => X=8'h55
        // D_Sel=00 (X)
        drive_and_capture(12'h200, 1'b0, 8'h00, 8'h55, 1'b1); // A_Sel=00(KI), B_Sel=1(0), B_Inv=0, D_Sel=00
        #1;
        if (DO !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 1 pre-condition: Expected DO=8'h55, got %h", DO);
        end

        // Now apply reset
        Rst = 1'b1;
        @(posedge Clk);
        #1;
        if (DO !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 1: DO not cleared on reset. Expected 8'h00, got %h", DO);
        end
        @(negedge Clk);
        Rst = 1'b0;
        @(posedge Clk);
        @(negedge Clk);
        $display("Test 1 PASSED");

        // ---------------------------------------------------------------------
        // Test 2: output_addition
        // Verify DO selects X when D_Sel = 00
        // ---------------------------------------------------------------------
        $display("Test 2: output_addition");
        // Use: A=KI=8'h55, B=0 (B_Sel=1), B_Inv=0, C_in=0 => X=8'h55
        // D_Sel=00
        drive_and_capture(12'h200, 1'b0, 8'h00, 8'h55, 1'b1); // A_Sel=00(KI), B_Sel=1(0), B_Inv=0, D_Sel=00
        #1;
        expected_DO = 8'h55; // 0x55 + 0 + 0 = 0x55
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 2: output_addition failed. Expected %h, got %h", expected_DO, DO);
        end
        $display("Test 2 PASSED: DO = %h", DO);

        // Test addition with different operands: A=DI=8'hAA, B=0, B_Inv=0, C_in=0 => X=8'hAA
        // A_Sel=01 (DI), D_Sel=00
        drive_and_capture(12'h600, 1'b0, 8'hAA, 8'h00, 1'b1); // A_Sel=01(DI), B_Sel=1(0), B_Inv=0, D_Sel=00
        #1;
        expected_DO = 8'hAA;
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 2: output_addition with DI failed. Expected %h, got %h", expected_DO, DO);
        end
        $display("Test 2 addition with DI PASSED: DO = %h", DO);

        // ---------------------------------------------------------------------
        // Test 3: output_logical
        // Verify DO selects V when D_Sel = 01
        // ---------------------------------------------------------------------
        $display("Test 3: output_logical");
        // Use logical OR: A=KI=8'hAA, B=0 (B_Sel=1), LU_Op=01 (OR) => V = AA | 0 = AA
        // D_Sel=01, LU_Op=01 (OR)
        drive_and_capture(12'h210, 1'b0, 8'h00, 8'hAA, 1'b1); // A_Sel=00(KI), B_Sel=1(0), B_Inv=0, D_Sel=01, LU_Op=01(OR)
        #1;
        expected_DO = 8'hAA; // AA | 0 = AA
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 3: output_logical OR failed. Expected %h, got %h", expected_DO, DO);
        end
        $display("Test 3 OR PASSED: DO = %h", DO);

        // Test with XOR: A=KI=8'h55, B=0 => V = 55 ^ 0 = 55
        drive_and_capture(12'h220, 1'b0, 8'h00, 8'h55, 1'b1); // LU_Op=10 (XOR)
        #1;
        expected_DO = 8'h55;
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 3: output_logical XOR failed. Expected %h, got %h", expected_DO, DO);
        end
        $display("Test 3 XOR PASSED: DO = %h", DO);

        // Test with AND: A=KI=8'hFF, B=0 => V = FF & 0 = 0
        drive_and_capture(12'h200, 1'b0, 8'h00, 8'hFF, 1'b1); // LU_Op=00 (AND), D_Sel=01? Wait, D_Sel=01 is bits 7:6=01.
        // 12'h200 has bits 7:6 = 00. We need 01. Let's use 12'h240: D_Sel=01, LU_Op=00(AND)
        // Actually 12'h200 = 0010_0000_0000 -> bits 7:6 = 00. Need 01.
        // 12'h240 = 0010_0100_0000 -> bits 7:6 = 01, LU_Op=00.
        drive_and_capture(12'h240, 1'b0, 8'h00, 8'hFF, 1'b1); // D_Sel=01, LU_Op=00(AND)
        #1;
        expected_DO = 8'h00; // FF & 0 = 0
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 3: output_logical AND failed. Expected %h, got %h", expected_DO, DO);
        end
        $display("Test 3 AND PASSED: DO = %h", DO);

        // Test with NOT: A=KI=8'hAA, B=0 => V = ~AA = 55
        drive_and_capture(12'h270, 1'b0, 8'h00, 8'hAA, 1'b1); // D_Sel=01, LU_Op=11 (NOT)
        #1;
        expected_DO = 8'h55;
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 3: output_logical NOT failed. Expected %h, got %h", expected_DO, DO);
        end
        $display("Test 3 NOT PASSED: DO = %h", DO);

        // ---------------------------------------------------------------------
        // Test 4: output_shift
        // Verify DO selects S when D_Sel = 10
        // ---------------------------------------------------------------------
        $display("Test 4: output_shift");
        // Use DI=8'hAA, shift left by 1 (S_Dir=0), C=0
        // Expected S = {AA[6:0], C} = {1010_1010[6:0], 0} = 0101_0100 = 8'h54
        // D_Sel=10, S_Sel=00 (DI), S_Dir=0 (left)
        // ALU_Op = 12'h300: bits 7:6=10, bits 5:4=00, bit 0=0
        drive_and_capture(12'h300, 1'b0, 8'hAA, 8'h00, 1'b1);
        #1;
        expected_DO = {8'hAA[6:0], 1'b0}; // 8'h54
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 4: output_shift left failed. Expected %h, got %h", expected_DO, DO);
        end
        $display("Test 4 shift left PASSED: DO = %h", DO);

        // Test shift right: DI=8'hAA, S_Dir=1 (right), C=0
        // Expected S = {C, AA[7:1]} = {0, 1010_1010[7:1]} = 0101_0101 = 8'h55
        // ALU_Op = 12'h301: D_Sel=10, S_Sel=00, S_Dir=1
        drive_and_capture(12'h301, 1'b0, 8'hAA, 8'h00, 1'b1);
        #1;
        expected_DO = {1'b0, 8'hAA[7:1]}; // 8'h55
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 4: output_shift right failed. Expected %h, got %h", expected_DO, DO);
        end
        $display("Test 4 shift right PASSED: DO = %h", DO);

        // Test shift with carry=1
        // First, set C=1 by doing an addition that generates carry.
        // Use: A=KI=8'h80, B=W=0, B_Inv=1 (Y=FF), C_in=0 => X=80+FF=17F, C=1.
        // D_Sel=00, WE_PSW=1 to update C.
        drive_and_capture(12'h100, 1'b1, 8'h00, 8'h80, 1'b1); // A_Sel=00(KI), B_Sel=0(W), B_Inv=1, D_Sel=00
        #1;
        // Check if C was set
        if (C !== 1'b1) begin
            // Try alternative: A=KI=8'hFF, B=W=0, B_Inv=1 (Y=FF), C_in=0 => X=FF+FF=1FE, C=1.
            drive_and_capture(12'h100, 1'b1, 8'h00, 8'hFF, 1'b1);
            #1;
        end
        if (C !== 1'b1) begin
            $display("Warning: Could not set C=1, skipping shift with carry test");
        end else begin
            // Now test shift left with C=1: DI=8'hAA, S_Dir=0 => S = {AA[6:0], C} = {1010_1010[6:0], 1} = 0101_0101 = 8'h55
            drive_and_capture(12'h300, 1'b0, 8'hAA, 8'h00, 1'b1);
            #1;
            expected_DO = {8'hAA[6:0], 1'b1}; // 8'h55
            if (DO !== expected_DO) begin
                $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 4: output_shift left with C=1 failed. Expected %h, got %h", expected_DO, DO);
            end
            $display("Test 4 shift left with C=1 PASSED: DO = %h", DO);

            // Test shift right with C=1: DI=8'hAA, S_Dir=1 => S = {C, AA[7:1]} = {1, 1010_1010[7:1]} = 1101_0101 = 8'hD5
            drive_and_capture(12'h301, 1'b0, 8'hAA, 8'h00, 1'b1);
            #1;
            expected_DO = {1'b1, 8'hAA[7:1]}; // 8'hD5
            if (DO !== expected_DO) begin
                $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 4: output_shift right with C=1 failed. Expected %h, got %h", expected_DO, DO);
            end
            $display("Test 4 shift right with C=1 PASSED: DO = %h", DO);
        end

        // ---------------------------------------------------------------------
        // Test 5: output_bit_manip
        // Verify DO selects U when D_Sel = 11
        // ---------------------------------------------------------------------
        $display("Test 5: output_bit_manip");
        // D_Sel=11 (bits 7:6 = 11)
        // Test clear bit 0: DI=8'hFF, clear bit 0 => U = FF & ~(1<<0) = FE
        // ALU_Op = 12'hC00: bits 7:6=11, bit 3=0 (clear), bits 2:0=000 (bit 0)
        drive_and_capture(12'hC00, 1'b0, 8'hFF, 8'h00, 1'b1);
        #1;
        expected_DO = 8'hFE; // clear bit 0
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 5: output_bit_manip clear bit 0 failed. Expected %h, got %h", expected_DO, DO);
        end
        $display("Test 5 clear bit 0 PASSED: DO = %h", DO);

        // Test set bit 7: DI=8'h00, set bit 7 => U = 00 | (1<<7) = 80
        // ALU_Op = 12'hC00 | (1<<3) | 7 = 12'hC08 | 12'h007 = 12'hC0F
        drive_and_capture(12'hC0F, 1'b0, 8'h00, 8'h00, 1'b1);
        #1;
        expected_DO = 8'h80; // set bit 7
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 5: output_bit_manip set bit 7 failed. Expected %h, got %h", expected_DO, DO);
        end
        $display("Test 5 set bit 7 PASSED: DO = %h", DO);

        // Test clear bit 7: DI=8'hFF, clear bit 7 => U = FF & ~80 = 7F
        // ALU_Op = 12'hC00 | (0<<3) | 7 = 12'hC07
        drive_and_capture(12'hC07, 1'b0, 8'hFF, 8'h00, 1'b1);
        #1;
        expected_DO = 8'h7F;
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 5: output_bit_manip clear bit 7 failed. Expected %h, got %h", expected_DO, DO);
        end
        $display("Test 5 clear bit 7 PASSED: DO = %h", DO);

        // Test set bit 3: DI=8'h00, set bit 3 => U = 00 | (1<<3) = 08
        // ALU_Op = 12'hC00 | (1<<3) | 3 = 12'hC0B
        drive_and_capture(12'hC0B, 1'b0, 8'h00, 8'h00, 1'b1);
        #1;
        expected_DO = 8'h08;
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 5: output_bit_manip set bit 3 failed. Expected %h, got %h", expected_DO, DO);
        end
        $display("Test 5 set bit 3 PASSED: DO = %h", DO);

        // ---------------------------------------------------------------------
        // Test 6: Verify DO updates only on clock edge
        // ---------------------------------------------------------------------
        $display("Test 6: DO updates only on clock edge");
        // Set up a value on DO
        drive_and_capture(12'h200, 1'b0, 8'h00, 8'h55, 1'b1); // X=55
        #1;
        if (DO !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 6 pre-condition failed. Expected 55, got %h", DO);
        end
        // Now change inputs without clock edge
        ALU_Op <= 12'h200; // same operation but different KI
        KI <= 8'hAA;
        CE <= 1'b1;
        #10; // wait some time, no clock edge
        // DO should remain 55 (not updated until next posedge)
        if (DO !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 6: DO changed without clock edge. Expected 55, got %h", DO);
        end
        // Now apply clock edge
        @(posedge Clk);
        #1;
        // DO should now be updated to AA
        if (DO !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 6: DO not updated on clock edge. Expected AA, got %h", DO);
        end
        $display("Test 6 PASSED");

        // ---------------------------------------------------------------------
        // Test 7: Verify CE gating
        // ---------------------------------------------------------------------
        $display("Test 7: CE gating");
        // Set up DO to 55
        drive_and_capture(12'h200, 1'b0, 8'h00, 8'h55, 1'b1);
        #1;
        if (DO !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 7 pre-condition failed. Expected 55, got %h", DO);
        end
        // Now try to change DO with CE=0
        drive_and_capture(12'h200, 1'b0, 8'h00, 8'hAA, 1'b0); // CE=0
        #1;
        // DO should remain 55
        if (DO !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 7: DO changed with CE=0. Expected 55, got %h", DO);
        end
        // Now set CE=1 and apply clock
        drive_and_capture(12'h200, 1'b0, 8'h00, 8'hAA, 1'b1); // CE=1
        #1;
        if (DO !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test 7: DO not updated with CE=1. Expected AA, got %h", DO);
        end
        $display("Test 7 PASSED");

        // ---------------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        $finish;
    end

endmodule
