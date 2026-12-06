module tb_REQ_ALU_OPERAND_SELECTION;

    // DUT interface signals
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

    // ALU_Op bit positions based on specification
    localparam A_SEL_BIT = 9;
    localparam B_SEL_BIT = 8;
    localparam B_INV_BIT = 7;
    localparam OP_ADD     = 7'b000_0000;

    // Track expected W value independently
    reg [7:0] expected_w;

    // Task to apply reset and initialize
    task automatic init;
    begin
        Clk = 0;
        Rst = 1;
        CE = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        expected_w = 8'h00;
        #20;
        Rst = 0;
        #10;
        CE = 1;
        // After reset, sample W to establish baseline
        // Specification does not guarantee W reset value, so we read it
        @(posedge Clk);
        #1;
        expected_w = W;
    end
    endtask

    // Task to apply an ALU operation and check DO combinationally
    // This task does NOT advance the clock; it checks combinational DO output
    // based on current W value and the specified operands.
    task automatic check_alu_operation;
        input [7:0] di_val;
        input [7:0] ki_val;
        input       a_sel;
        input       b_sel;
        input       b_inv;
        input [7:0] w_current;
        input [7:0] expected_do;

        reg [11:0] alu_op_val;
        reg [7:0]  a_operand;
        reg [7:0]  b_operand;
        reg [7:0]  y_operand;
        reg [8:0]  sum;
        reg [7:0]  expected;
    begin
        // Build ALU_Op for addition with specified operand selection
        alu_op_val = 12'b0;
        alu_op_val[A_SEL_BIT] = a_sel;
        alu_op_val[B_SEL_BIT] = b_sel;
        alu_op_val[B_INV_BIT] = b_inv;
        alu_op_val[6:0] = OP_ADD;

        // Set inputs
        DI = di_val;
        KI = ki_val;
        ALU_Op = alu_op_val;
        WE_PSW = 1'b0;
        CE = 1'b1;

        // Wait for combinational settling
        #1;

        // Compute expected operands
        a_operand = a_sel ? ki_val : di_val;
        b_operand = b_sel ? w_current : 8'h00;
        y_operand = b_inv ? ~b_operand : b_operand;

        // Addition with carry-in = 0
        sum = {1'b0, a_operand} + {1'b0, y_operand} + 9'h00;
        expected = sum[7:0];

        // Check DO
        if (DO !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] DO mismatch. A_Sel=%0b B_Sel=%0b B_Inv=%0b DI=%h KI=%h W=%h Expected=%h Got=%h",
                   a_sel, b_sel, b_inv, di_val, ki_val, w_current, expected, DO);
        end
    end
    endtask

    // Task to advance one clock cycle and optionally update expected W
    // if the current operation writes to W (WE_W derived from ALU_Op).
    // Since we don't know the exact WE_W encoding, we sample W after the edge
    // and update expected_w for subsequent tests.
    task automatic advance_clock;
    begin
        @(posedge Clk);
        #1;
        // Sample actual W value for future operand selection tests
        expected_w = W;
    end
    endtask

    // Main test sequence
    initial begin
        init();

        // At this point, expected_w holds whatever W is after reset.
        // We will test operand selection relative to this value.

        // Test 1: a_sel_immediate, b_sel_w_register, b_not_inverted
        // A=KI=0x33, B=W=expected_w, Y=expected_w, sum=0x33+expected_w
        check_alu_operation(8'hFF, 8'h33, 1'b1, 1'b1, 1'b0, expected_w, 8'h33 + expected_w);
        advance_clock();

        // Test 2: a_sel_data_input, b_sel_w_register, b_not_inverted
        // A=DI=0x0F, B=W=expected_w, Y=expected_w, sum=0x0F+expected_w
        check_alu_operation(8'h0F, 8'hFF, 1'b0, 1'b1, 1'b0, expected_w, 8'h0F + expected_w);
        advance_clock();

        // Test 3: a_sel_immediate, b_sel_zero, b_not_inverted
        // A=KI=0x55, B=0, Y=0, sum=0x55
        check_alu_operation(8'hFF, 8'h55, 1'b1, 1'b0, 1'b0, expected_w, 8'h55);
        advance_clock();

        // Test 4: a_sel_data_input, b_sel_zero, b_not_inverted
        // A=DI=0xAA, B=0, Y=0, sum=0xAA
        check_alu_operation(8'hAA, 8'hFF, 1'b0, 1'b0, 1'b0, expected_w, 8'hAA);
        advance_clock();

        // Test 5: b_inverted with b_sel_w_register
        // A=KI=0x01, B=W=expected_w, Y=~expected_w, sum=0x01+~expected_w
        check_alu_operation(8'hFF, 8'h01, 1'b1, 1'b1, 1'b1, expected_w, 8'h01 + (~expected_w));
        advance_clock();

        // Test 6: b_inverted with b_sel_zero
        // A=DI=0x10, B=0, Y=~0=0xFF, sum=0x10+0xFF=0x10F -> 0x0F
        check_alu_operation(8'h10, 8'hFF, 1'b0, 1'b0, 1'b1, expected_w, 8'h0F);
        advance_clock();

        // Test 7: Corner case - all zeros with b_sel_w_register
        // A=DI=0x00, B=W=expected_w, Y=expected_w, sum=expected_w
        check_alu_operation(8'h00, 8'h00, 1'b0, 1'b1, 1'b0, expected_w, expected_w);
        advance_clock();

        // Test 8: Corner case - all ones with inversion, b_sel_w_register
        // A=DI=0xFF, B=W=expected_w, Y=~expected_w, sum=0xFF+~expected_w
        check_alu_operation(8'hFF, 8'h00, 1'b0, 1'b1, 1'b1, expected_w, 8'hFF + (~expected_w));
        advance_clock();

        // Test 9: Verify that A_Sel switches correctly between KI and DI
        // Use b_sel_zero to isolate A operand
        check_alu_operation(8'h78, 8'h9A, 1'b0, 1'b0, 1'b0, expected_w, 8'h78);
        advance_clock();
        check_alu_operation(8'h78, 8'h9A, 1'b1, 1'b0, 1'b0, expected_w, 8'h9A);
        advance_clock();

        // Test 10: Verify B_Sel switches between W and zero
        // A=KI=0x42, B=W vs B=0
        check_alu_operation(8'h00, 8'h42, 1'b1, 1'b1, 1'b0, expected_w, 8'h42 + expected_w);
        advance_clock();
        check_alu_operation(8'h00, 8'h42, 1'b1, 1'b0, 1'b0, expected_w, 8'h42);
        advance_clock();

        // Test 11: Verify B_Inv toggles inversion
        // A=KI=0x01, B=W, compare inverted vs non-inverted
        check_alu_operation(8'h00, 8'h01, 1'b1, 1'b1, 1'b0, expected_w, 8'h01 + expected_w);
        advance_clock();
        check_alu_operation(8'h00, 8'h01, 1'b1, 1'b1, 1'b1, expected_w, 8'h01 + (~expected_w));
        advance_clock();

        // Test 12: Verify operand selection is combinational (no clock needed)
        // Change inputs and check DO updates without clock edge
        check_alu_operation(8'h11, 8'h22, 1'b0, 1'b0, 1'b0, expected_w, 8'h11);
        check_alu_operation(8'h11, 8'h22, 1'b1, 1'b0, 1'b0, expected_w, 8'h22);
        check_alu_operation(8'h11, 8'h22, 1'b0, 1'b1, 1'b0, expected_w, 8'h11 + expected_w);
        check_alu_operation(8'h11, 8'h22, 1'b1, 1'b1, 1'b0, expected_w, 8'h22 + expected_w);
        advance_clock();

        // All tests passed
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        $finish;
    end

endmodule
