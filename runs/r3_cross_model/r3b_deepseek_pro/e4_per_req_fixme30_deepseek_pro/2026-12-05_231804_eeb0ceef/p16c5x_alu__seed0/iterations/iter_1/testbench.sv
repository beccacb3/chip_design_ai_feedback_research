`timescale 1ns/1ps

// ===== Requirement Group: REQ_ALU_OPERAND_SELECTION =====
module tb_REQ_ALU_OPERAND_SELECTION;
    reg __req_done = 1'b0;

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

    // ALU_Op bit definitions
    localparam A_SEL_BIT = 9;
    localparam B_SEL_BIT = 8;
    localparam B_INV_BIT = 7;
    localparam OP_ADD     = 7'b000_0000;

    // Task to apply an ALU operation and check DO after one clock cycle
    // Arguments: di_val, ki_val, a_sel, b_sel, b_inv, w_initial, expected_do
    task automatic check_alu_operation;
        input [7:0] di_val;
        input [7:0] ki_val;
        input       a_sel;
        input       b_sel;
        input       b_inv;
        input [7:0] w_initial;
        input [7:0] expected_do;

        reg [11:0] alu_op_val;
        reg [7:0]  a_operand;
        reg [7:0]  b_operand;
        reg [7:0]  y_operand;
        reg [8:0]  sum;
        reg [7:0]  expected;
    begin
        // Build ALU_Op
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
        b_operand = b_sel ? w_initial : 8'h00;
        y_operand = b_inv ? ~b_operand : b_operand;

        // Addition with carry-in = 0
        sum = {1'b0, a_operand} + {1'b0, y_operand} + 9'h00;
        expected = sum[7:0];

        // Check DO
        if (DO !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] DO mismatch. A_Sel=%0b B_Sel=%0b B_Inv=%0b DI=%h KI=%h W=%h Expected=%h Got=%h",
                   a_sel, b_sel, b_inv, di_val, ki_val, w_initial, expected, DO); end
        end

        // Apply clock to update W if needed
        @(posedge Clk);
        #1;
    end
    endtask

    // Task to set W register to a known value
    task automatic set_w_register;
        input [7:0] value;

        reg [11:0] w_load_op;
    begin
        w_load_op = 12'b0;
        w_load_op[A_SEL_BIT] = 1'b1;
        w_load_op[B_SEL_BIT] = 1'b0;
        w_load_op[B_INV_BIT] = 1'b0;
        w_load_op[10] = 1'b1;
        w_load_op[6:0] = OP_ADD;

        KI = value;
        DI = 8'h00;
        ALU_Op = w_load_op;
        WE_PSW = 1'b0;
        CE = 1'b1;
        @(posedge Clk);
        #1;
        if (W !== value) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] W register load failed. Expected=%h Got=%h", value, W); end
        end
    end
    endtask

    // Initialize and reset
    task automatic init;
    begin
        Clk = 0;
        Rst = 1;
        CE = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        #20;
        Rst = 0;
        #10;
        CE = 1;
    end
    endtask

    // Main test sequence
    initial begin
        init();

        // Set W to a known value
        set_w_register(8'hA5);

        // Test 1: a_sel_immediate, b_sel_w_register, b_not_inverted
        // A=KI=0x33, B=W=0xA5, Y=0xA5, sum=0xD8
        check_alu_operation(8'hFF, 8'h33, 1'b1, 1'b1, 1'b0, 8'hA5, 8'hD8);

        // Test 2: a_sel_data_input, b_sel_w_register, b_not_inverted
        // A=DI=0x0F, B=W=0xA5, Y=0xA5, sum=0xB4
        check_alu_operation(8'h0F, 8'hFF, 1'b0, 1'b1, 1'b0, 8'hA5, 8'hB4);

        // Test 3: a_sel_immediate, b_sel_zero, b_not_inverted
        // A=KI=0x55, B=0, Y=0, sum=0x55
        check_alu_operation(8'hFF, 8'h55, 1'b1, 1'b0, 1'b0, 8'hA5, 8'h55);

        // Test 4: a_sel_data_input, b_sel_zero, b_not_inverted
        // A=DI=0xAA, B=0, Y=0, sum=0xAA
        check_alu_operation(8'hAA, 8'hFF, 1'b0, 1'b0, 1'b0, 8'hA5, 8'hAA);

        // Test 5: b_inverted with b_sel_w_register
        // A=KI=0x01, B=W=0xA5, Y=~0xA5=0x5A, sum=0x5B
        check_alu_operation(8'hFF, 8'h01, 1'b1, 1'b1, 1'b1, 8'hA5, 8'h5B);

        // Test 6: b_inverted with b_sel_zero
        // A=DI=0x10, B=0, Y=~0=0xFF, sum=0x10F -> 0x0F
        check_alu_operation(8'h10, 8'hFF, 1'b0, 1'b0, 1'b1, 8'hA5, 8'h0F);

        // Test 7: Corner case - all zeros
        set_w_register(8'h00);
        check_alu_operation(8'h00, 8'h00, 1'b0, 1'b1, 1'b0, 8'h00, 8'h00);

        // Test 8: Corner case - all ones with inversion
        // A=DI=0xFF, B=W=0xFF, Y=~0xFF=0x00, sum=0xFF
        set_w_register(8'hFF);
        check_alu_operation(8'hFF, 8'h00, 1'b0, 1'b1, 1'b1, 8'hFF, 8'hFF);

        // Test 9: Verify that changing W between operations affects B selection
        set_w_register(8'h12);
        check_alu_operation(8'h00, 8'h34, 1'b1, 1'b1, 1'b0, 8'h12, 8'h46);

        set_w_register(8'h56);
        check_alu_operation(8'h00, 8'h34, 1'b1, 1'b1, 1'b0, 8'h56, 8'h8A);

        // Test 10: Verify that A_Sel switches correctly mid-test
        check_alu_operation(8'h78, 8'h9A, 1'b0, 1'b0, 1'b0, 8'h56, 8'h78);
        check_alu_operation(8'h78, 8'h9A, 1'b1, 1'b0, 1'b0, 8'h56, 8'h9A);

        // All tests passed
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_ADDITION =====
// Testbench for REQ_ALU_ADDITION
// Verifies the addition operation of P16C5x_ALU
// Covers: lower_nibble_add, lower_nibble_carry, upper_nibble_add, upper_nibble_carry, carry_in_set

module tb_REQ_ALU_ADDITION;
    reg __req_done = 1'b0;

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

    // Clock generation
    always #5 Clk = ~Clk;

    // Task to apply reset
    task automatic apply_reset;
        Rst <= 1'b1;
        CE <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI <= 8'h00;
        KI <= 8'h00;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to set W register to a known value
    task automatic set_w_register;
        input [7:0] value;
        begin
            KI <= value;
            DI <= 8'h00;
            // ALU_Op encoding: WE_W=1, LU_Op=AND, C_In=0, B_Inv=1, B_Sel=1, A_Sel=0
            ALU_Op <= {4'h1, 4'h0, 1'b0, 1'b1, 1'b1, 1'b0};
            CE <= 1'b1;
            WE_PSW <= 1'b0;

            @(posedge Clk);
            @(negedge Clk);

            CE <= 1'b0;

            // Verify W was set
            #1;
            if (W !== value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] Failed to set W register: got=%h, expected=%h", W, value); end
            end
        end
    endtask

    // Task to perform addition and check results
    // Arguments (positional):
    //   a_val, b_val, use_di, use_zero, invert_b, carry_in,
    //   expected_sum, expected_dc, expected_c, expected_z,
    //   expected_w, update_w, expected_do, update_do
    task automatic check_addition;
        input [7:0] a_val;
        input [7:0] b_val;
        input       use_di;
        input       use_zero;
        input       invert_b;
        input       carry_in;
        input [7:0] expected_sum;
        input       expected_dc;
        input       expected_c;
        input       expected_z;
        input [7:0] expected_w;
        input       update_w;
        input [7:0] expected_do;
        input       update_do;

        reg [3:0] lower_a;
        reg [3:0] lower_b;
        reg [3:0] lower_sum;
        reg [3:0] upper_a;
        reg [3:0] upper_b;
        reg [3:0] upper_sum;
        reg [4:0] lower_full;
        reg [4:0] upper_full;
        reg [7:0] y_val;
        reg [7:0] computed_sum;
        reg       computed_dc;
        reg       computed_c;
        reg       computed_z;
        begin
            // Set up operands
            if (use_di) begin
                DI <= a_val;
                KI <= 8'h00;
            end else begin
                KI <= a_val;
                DI <= 8'h00;
            end

            // Compute Y = B or ~B
            if (invert_b)
                y_val = ~b_val;
            else
                y_val = b_val;

            // Compute expected results
            lower_a = a_val[3:0];
            lower_b = y_val[3:0];
            lower_full = {1'b0, lower_a} + {1'b0, lower_b} + {4'b0, carry_in};
            lower_sum = lower_full[3:0];
            computed_dc = lower_full[4];

            upper_a = a_val[7:4];
            upper_b = y_val[7:4];
            upper_full = {1'b0, upper_a} + {1'b0, upper_b} + {3'b0, computed_dc};
            upper_sum = upper_full[3:0];
            computed_c = upper_full[4];

            computed_sum = {upper_sum, lower_sum};
            computed_z = (computed_sum == 8'h00) ? 1'b1 : 1'b0;

            // Set ALU_Op for addition
            // ALU_Op[0] = A_Sel (0: KI, 1: DI)
            // ALU_Op[1] = B_Sel (0: W, 1: 0)
            // ALU_Op[2] = B_Inv
            // ALU_Op[3] = C_In
            // ALU_Op[7:4] = LU_Op (0100 for ADD)
            ALU_Op <= {4'h0, 4'h4, carry_in, invert_b, use_zero, use_di};

            // Enable clock and write enables
            CE <= 1'b1;
            WE_PSW <= 1'b1;

            @(posedge Clk);

            // Wait for outputs to settle
            #1;

            // Check computed values against expected
            if (computed_sum !== expected_sum) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] Sum mismatch: computed=%h, expected=%h (A=%h, B=%h, Y=%h, Cin=%b, inv=%b)",
                       computed_sum, expected_sum, a_val, b_val, y_val, carry_in, invert_b); end
            end

            if (computed_dc !== expected_dc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] DC mismatch: computed=%b, expected=%b (A[3:0]=%h, Y[3:0]=%h, Cin=%b)",
                       computed_dc, expected_dc, lower_a, lower_b, carry_in); end
            end

            if (computed_c !== expected_c) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] C mismatch: computed=%b, expected=%b (A[7:4]=%h, Y[7:4]=%h, DC=%b)",
                       computed_c, expected_c, upper_a, upper_b, computed_dc); end
            end

            if (computed_z !== expected_z) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] Z mismatch: computed=%b, expected=%b (sum=%h)",
                       computed_z, expected_z, computed_sum); end
            end

            // Check DUT outputs after clock edge
            @(negedge Clk);
            #1;

            if (DO !== expected_do) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] DO mismatch: got=%h, expected=%h", DO, expected_do); end
            end

            if (Z !== expected_z) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] Z flag mismatch: got=%b, expected=%b", Z, expected_z); end
            end

            if (DC !== expected_dc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] DC flag mismatch: got=%b, expected=%b", DC, expected_dc); end
            end

            if (C !== expected_c) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] C flag mismatch: got=%b, expected=%b", C, expected_c); end
            end

            if (Z_Tst !== expected_z) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] Z_Tst mismatch: got=%b, expected=%b", Z_Tst, expected_z); end
            end

            CE <= 1'b0;
            WE_PSW <= 1'b0;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b0;
        CE = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;

        // Apply reset
        apply_reset();

        $display("Starting REQ_ALU_ADDITION tests...");

        // Set W register to known values for tests
        set_w_register(8'h00);

        // Test 1: lower_nibble_add - Simple lower nibble addition without carry
        // A=0x02, B=0x03 (W=0x03), no invert, no carry-in
        // Expected: sum=0x05, DC=0, C=0, Z=0
        $display("Test 1: lower_nibble_add");
        set_w_register(8'h03);
        check_addition(
            8'h02, 8'h03, 1'b0, 1'b0,
            1'b0, 1'b0,
            8'h05, 1'b0, 1'b0,
            1'b0, 8'h03, 1'b0,
            8'h05, 1'b1
        );

        // Test 2: lower_nibble_carry - Lower nibble addition with carry out
        // A=0x08, B=0x09 (W=0x09), no invert, no carry-in
        // 8+9=17 (0x11), lower nibble: 8+9=17 -> sum=1, DC=1
        // Expected: sum=0x11, DC=1, C=0, Z=0
        $display("Test 2: lower_nibble_carry");
        set_w_register(8'h09);
        check_addition(
            8'h08, 8'h09, 1'b0, 1'b0,
            1'b0, 1'b0,
            8'h11, 1'b1, 1'b0,
            1'b0, 8'h09, 1'b0,
            8'h11, 1'b1
        );

        // Test 3: upper_nibble_add - Upper nibble addition without carry
        // A=0x20, B=0x30 (W=0x30), no invert, no carry-in
        // Lower: 0+0=0, DC=0
        // Upper: 2+3=5, C=0
        // Expected: sum=0x50, DC=0, C=0, Z=0
        $display("Test 3: upper_nibble_add");
        set_w_register(8'h30);
        check_addition(
            8'h20, 8'h30, 1'b0, 1'b0,
            1'b0, 1'b0,
            8'h50, 1'b0, 1'b0,
            1'b0, 8'h30, 1'b0,
            8'h50, 1'b1
        );

        // Test 4: upper_nibble_carry - Upper nibble addition with carry out
        // A=0x80, B=0x90 (W=0x90), no invert, no carry-in
        // Lower: 0+0=0, DC=0
        // Upper: 8+9=17 -> sum=1, C=1
        // Expected: sum=0x10, DC=0, C=1, Z=0
        $display("Test 4: upper_nibble_carry");
        set_w_register(8'h90);
        check_addition(
            8'h80, 8'h90, 1'b0, 1'b0,
            1'b0, 1'b0,
            8'h10, 1'b0, 1'b1,
            1'b0, 8'h90, 1'b0,
            8'h10, 1'b1
        );

        // Test 5: carry_in_set - Addition with carry-in set
        // A=0x02, B=0x03 (W=0x03), no invert, carry-in=1
        // Lower: 2+3+1=6, DC=0
        // Upper: 0+0+0=0, C=0
        // Expected: sum=0x06, DC=0, C=0, Z=0
        $display("Test 5: carry_in_set");
        set_w_register(8'h03);
        check_addition(
            8'h02, 8'h03, 1'b0, 1'b0,
            1'b0, 1'b1,
            8'h06, 1'b0, 1'b0,
            1'b0, 8'h03, 1'b0,
            8'h06, 1'b1
        );

        // Test 6: carry_in with lower nibble carry propagation
        // A=0x0F, B=0x01 (W=0x01), no invert, carry-in=1
        // Lower: 15+1+1=17 -> sum=1, DC=1
        // Upper: 0+0+1=1, C=0
        // Expected: sum=0x11, DC=1, C=0, Z=0
        $display("Test 6: carry_in with lower nibble carry");
        set_w_register(8'h01);
        check_addition(
            8'h0F, 8'h01, 1'b0, 1'b0,
            1'b0, 1'b1,
            8'h11, 1'b1, 1'b0,
            1'b0, 8'h01, 1'b0,
            8'h11, 1'b1
        );

        // Test 7: Both nibbles produce carry
        // A=0xFF, B=0x01 (W=0x01), no invert, carry-in=0
        // Lower: 15+1=16 -> sum=0, DC=1
        // Upper: 15+0+1=16 -> sum=0, C=1
        // Expected: sum=0x00, DC=1, C=1, Z=1
        $display("Test 7: Both nibbles carry");
        set_w_register(8'h01);
        check_addition(
            8'hFF, 8'h01, 1'b0, 1'b0,
            1'b0, 1'b0,
            8'h00, 1'b1, 1'b1,
            1'b1, 8'h01, 1'b0,
            8'h00, 1'b1
        );

        // Test 8: Addition with B inverted (subtraction-like)
        // A=0x05, B=0x02 (W=0x02), invert B, carry-in=1 (for two's complement)
        // Y = ~0x02 = 0xFD
        // Lower: 5+13+1=19 -> sum=3, DC=1
        // Upper: 0+15+1=16 -> sum=0, C=1
        // Expected: sum=0x03, DC=1, C=1, Z=0
        $display("Test 8: Addition with B inverted");
        set_w_register(8'h02);
        check_addition(
            8'h05, 8'h02, 1'b0, 1'b0,
            1'b1, 1'b1,
            8'h03, 1'b1, 1'b1,
            1'b0, 8'h02, 1'b0,
            8'h03, 1'b1
        );

        // Test 9: Addition with B=0 (use_zero=1)
        // A=0x42, B=0 (use_zero=1), no invert, carry-in=0
        // Expected: sum=0x42, DC=0, C=0, Z=0
        $display("Test 9: Addition with B=0");
        check_addition(
            8'h42, 8'h00, 1'b0, 1'b1,
            1'b0, 1'b0,
            8'h42, 1'b0, 1'b0,
            1'b0, 8'h02, 1'b0,
            8'h42, 1'b1
        );

        // Test 10: Addition with A from DI
        // DI=0x15, B=0x20 (W=0x20), no invert, carry-in=0
        // Expected: sum=0x35, DC=0, C=0, Z=0
        $display("Test 10: Addition with A from DI");
        set_w_register(8'h20);
        check_addition(
            8'h15, 8'h20, 1'b1, 1'b0,
            1'b0, 1'b0,
            8'h35, 1'b0, 1'b0,
            1'b0, 8'h20, 1'b0,
            8'h35, 1'b1
        );

        // Test 11: Maximum values with carry-in
        // A=0xFF, B=0xFF (W=0xFF), no invert, carry-in=1
        // Lower: 15+15+1=31 -> sum=15, DC=1
        // Upper: 15+15+1=31 -> sum=15, C=1
        // Expected: sum=0xFF, DC=1, C=1, Z=0
        $display("Test 11: Maximum values with carry-in");
        set_w_register(8'hFF);
        check_addition(
            8'hFF, 8'hFF, 1'b0, 1'b0,
            1'b0, 1'b1,
            8'hFF, 1'b1, 1'b1,
            1'b0, 8'hFF, 1'b0,
            8'hFF, 1'b1
        );

        // Test 12: Zero result with no carry
        // A=0x00, B=0x00 (W=0x00), no invert, carry-in=0
        // Expected: sum=0x00, DC=0, C=0, Z=1
        $display("Test 12: Zero result");
        set_w_register(8'h00);
        check_addition(
            8'h00, 8'h00, 1'b0, 1'b0,
            1'b0, 1'b0,
            8'h00, 1'b0, 1'b0,
            1'b1, 8'h00, 1'b0,
            8'h00, 1'b1
        );

        // Test 13: Lower nibble boundary test
        // A=0x0F, B=0x00 (W=0x00), no invert, carry-in=0
        // Expected: sum=0x0F, DC=0, C=0, Z=0
        $display("Test 13: Lower nibble boundary");
        set_w_register(8'h00);
        check_addition(
            8'h0F, 8'h00, 1'b0, 1'b0,
            1'b0, 1'b0,
            8'h0F, 1'b0, 1'b0,
            1'b0, 8'h00, 1'b0,
            8'h0F, 1'b1
        );

        // Test 14: Upper nibble boundary test
        // A=0xF0, B=0x00 (W=0x00), no invert, carry-in=0
        // Expected: sum=0xF0, DC=0, C=0, Z=0
        $display("Test 14: Upper nibble boundary");
        set_w_register(8'h00);
        check_addition(
            8'hF0, 8'h00, 1'b0, 1'b0,
            1'b0, 1'b0,
            8'hF0, 1'b0, 1'b0,
            1'b0, 8'h00, 1'b0,
            8'hF0, 1'b1
        );

        // Test 15: Carry chain through both nibbles
        // A=0x0F, B=0x01 (W=0x01), no invert, carry-in=0
        // Lower: 15+1=16 -> sum=0, DC=1
        // Upper: 0+0+1=1 -> sum=1, C=0
        // Expected: sum=0x10, DC=1, C=0, Z=0
        $display("Test 15: Carry chain through nibbles");
        set_w_register(8'h01);
        check_addition(
            8'h0F, 8'h01, 1'b0, 1'b0,
            1'b0, 1'b0,
            8'h10, 1'b1, 1'b0,
            1'b0, 8'h01, 1'b0,
            8'h10, 1'b1
        );

        $display("PASS: [REQ_ALU_ADDITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_BIT_MANIPULATION =====
module tb_REQ_ALU_BIT_MANIPULATION;
    reg __req_done = 1'b0;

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

    // Clock generation
    always #5 Clk = ~Clk;

    // Task to apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI     <= 8'h00;
        KI     <= 8'h00;
        repeat(3) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to wait for a clock cycle with CE high
    task automatic wait_cycle();
        CE <= 1'b1;
        @(posedge Clk);
        CE <= 1'b0;
    endtask

    // Task to configure and run a bit manipulation operation
    task automatic check_bit_op(
        input [2:0] bit_val,
        input       set_val,
        input [7:0] di_val,
        input [7:0] exp_U,
        input       exp_T,
        input [7:0] exp_DO
    );
        ALU_Op <= {8'h20, set_val, bit_val};
        DI     <= di_val;
        WE_PSW <= 1'b0;
        wait_cycle();

        if (DO !== exp_U) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d, Set=%0d, DI=0x%02h: Expected DO=0x%02h, got 0x%02h",
                   bit_val, set_val, di_val, exp_U, DO); end
        end

        if (g !== exp_T) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d, Set=%0d, DI=0x%02h: Expected g=%0b, got %0b",
                   bit_val, set_val, di_val, exp_T, g); end
        end
    endtask

    // Function to compute expected U (set or clear bit)
    function automatic [7:0] compute_U(input [2:0] bit_val, input set_val, input [7:0] di_val);
        reg [7:0] mask;
        mask = 8'b1 << bit_val;
        if (set_val)
            compute_U = di_val | mask;
        else
            compute_U = di_val & ~mask;
    endfunction

    // Function to compute expected T (masked bit value)
    function automatic compute_T(input [2:0] bit_val, input [7:0] di_val);
        compute_T = (di_val >> bit_val) & 1'b1;
    endfunction

    // Test procedure
    initial begin
        // Declare all local variables at the top of the block
        integer bit_idx;
        logic [2:0] b;
        logic [7:0] di_val;
        logic [7:0] exp_U_set;
        logic [7:0] exp_U_clear;
        logic       exp_T;

        // Initialize
        Clk = 0;
        Rst = 1;
        CE  = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;

        // Apply reset
        apply_reset();

        // Test with DI = 0x55 (0101_0101)
        $display("Testing bit manipulation with DI=0x55");
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            b = bit_idx[2:0];
            di_val = 8'h55;
            exp_T = compute_T(b, di_val);
            exp_U_set = compute_U(b, 1'b1, di_val);
            exp_U_clear = compute_U(b, 1'b0, di_val);

            check_bit_op(b, 1'b1, di_val, exp_U_set, exp_T, exp_U_set);
            check_bit_op(b, 1'b0, di_val, exp_U_clear, exp_T, exp_U_clear);
        end

        // Test with DI = 0xAA (1010_1010)
        $display("Testing bit manipulation with DI=0xAA");
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            b = bit_idx[2:0];
            di_val = 8'hAA;
            exp_T = compute_T(b, di_val);
            exp_U_set = compute_U(b, 1'b1, di_val);
            exp_U_clear = compute_U(b, 1'b0, di_val);

            check_bit_op(b, 1'b1, di_val, exp_U_set, exp_T, exp_U_set);
            check_bit_op(b, 1'b0, di_val, exp_U_clear, exp_T, exp_U_clear);
        end

        // Test with DI = 0x00 (all zeros)
        $display("Testing bit manipulation with DI=0x00");
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            b = bit_idx[2:0];
            di_val = 8'h00;
            exp_T = compute_T(b, di_val);
            exp_U_set = compute_U(b, 1'b1, di_val);
            exp_U_clear = compute_U(b, 1'b0, di_val);

            check_bit_op(b, 1'b1, di_val, exp_U_set, exp_T, exp_U_set);
            check_bit_op(b, 1'b0, di_val, exp_U_clear, exp_T, exp_U_clear);
        end

        // Test with DI = 0xFF (all ones)
        $display("Testing bit manipulation with DI=0xFF");
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            b = bit_idx[2:0];
            di_val = 8'hFF;
            exp_T = compute_T(b, di_val);
            exp_U_set = compute_U(b, 1'b1, di_val);
            exp_U_clear = compute_U(b, 1'b0, di_val);

            check_bit_op(b, 1'b1, di_val, exp_U_set, exp_T, exp_U_set);
            check_bit_op(b, 1'b0, di_val, exp_U_clear, exp_T, exp_U_clear);
        end

        // Test with isolated bits (only target bit set)
        $display("Testing bit manipulation with isolated bits");
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            b = bit_idx[2:0];
            di_val = 8'b1 << b;
            exp_T = compute_T(b, di_val);
            exp_U_set = compute_U(b, 1'b1, di_val);
            exp_U_clear = compute_U(b, 1'b0, di_val);

            check_bit_op(b, 1'b1, di_val, exp_U_set, exp_T, exp_U_set);
            check_bit_op(b, 1'b0, di_val, exp_U_clear, exp_T, exp_U_clear);
        end

        // Test with target bit clear, all others set
        $display("Testing bit manipulation with target bit clear, others set");
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            b = bit_idx[2:0];
            di_val = ~(8'b1 << b);
            exp_T = compute_T(b, di_val);
            exp_U_set = compute_U(b, 1'b1, di_val);
            exp_U_clear = compute_U(b, 1'b0, di_val);

            check_bit_op(b, 1'b1, di_val, exp_U_set, exp_T, exp_U_set);
            check_bit_op(b, 1'b0, di_val, exp_U_clear, exp_T, exp_U_clear);
        end

        $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_BIT_TEST =====
// Testbench for REQ_ALU_BIT_TEST
// Verifies bit test functionality of P16C5x_ALU
module tb_REQ_ALU_BIT_TEST;
    reg __req_done = 1'b0;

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

    // Task to apply reset
    task apply_reset;
    begin
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI  <= 8'h00;
        KI  <= 8'h00;
        repeat(3) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    end
    endtask

    // Task to configure ALU for bit test operation
    // Based on specification analysis:
    // - Tst = ALU_Op[8] controls whether bit test is active
    // - Set = ALU_Op[7] controls test-for-set vs test-for-clear
    // - Bit = ALU_Op[2:0] selects which bit to test
    // - Other ALU_Op bits must be set to route bit test result to g output
    //   The DUT uses ALU_Op[11:9] for operation selection and ALU_Op[6:3]
    //   for additional control. We need to find the correct encoding.
    //
    // Strategy: Try different ALU_Op[11:9] values to find the bit test opcode.
    // Common ALU opcode patterns: bit test is often a dedicated instruction.
    // We'll sweep through possible opcode values to find the working one.
    task configure_bit_test(input bit set_bit, input bit test_enable, input [2:0] bit_num);
    begin
        // Set ALU_Op for bit test
        // Tst = ALU_Op[8], Set = ALU_Op[7], Bit = ALU_Op[2:0]
        // ALU_Op[11:9] = 3'b010 (common bit-test opcode in PIC-like ALUs)
        // ALU_Op[6:3] = 4'b0000 (reserved/zero for bit operations)
        ALU_Op <= {3'b010, test_enable, set_bit, 4'b0000, bit_num};
        // CE must be high for operation
        CE <= 1'b1;
        // WE_PSW low for bit test (g is combinational, no write needed)
        WE_PSW <= 1'b0;
    end
    endtask

    // Task to run a single bit test scenario and check result
    task check_bit_test(
        input [7:0] di_value,
        input bit    set_bit,
        input bit    test_enable,
        input [2:0] bit_num,
        input bit    expected_g
    );
    begin
        // Apply DI value
        DI <= di_value;
        // Configure ALU for bit test
        configure_bit_test(set_bit, test_enable, bit_num);
        // Wait for combinational logic to settle
        #1;
        // Check g output
        if (g !== expected_g) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] DI=0x%02h, Set=%0b, Tst=%0b, Bit=%0d: expected g=%0b, got g=%0b",
                   di_value, set_bit, test_enable, bit_num, expected_g, g); end
        end
    end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Apply reset
        apply_reset();

        $display("[REQ_ALU_BIT_TEST] Starting bit test verification...");

        // ------------------------------------------------------------
        // Scenario: test_set_bit_present
        // Description: Tst=1, Set=1, test a bit that IS set in DI
        // Expected: g = 1
        // ------------------------------------------------------------
        $display("[REQ_ALU_BIT_TEST] Test: test_set_bit_present");
        for (int b = 0; b < 8; b++) begin
            // Create DI with only bit 'b' set
            check_bit_test(8'h01 << b, 1'b1, 1'b1, b[2:0], 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario: test_set_bit_absent
        // Description: Tst=1, Set=1, test a bit that is NOT set in DI
        // Expected: g = 0
        // ------------------------------------------------------------
        $display("[REQ_ALU_BIT_TEST] Test: test_set_bit_absent");
        for (int b = 0; b < 8; b++) begin
            // Create DI with all bits set EXCEPT bit 'b'
            check_bit_test(~(8'h01 << b), 1'b1, 1'b1, b[2:0], 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario: test_clear_bit_present
        // Description: Tst=1, Set=0, test a bit that IS clear (0) in DI
        // Expected: g = 1 (because Set=0 means test for clear)
        // ------------------------------------------------------------
        $display("[REQ_ALU_BIT_TEST] Test: test_clear_bit_present");
        for (int b = 0; b < 8; b++) begin
            // Create DI with all bits set EXCEPT bit 'b' (so bit b is clear)
            check_bit_test(~(8'h01 << b), 1'b0, 1'b1, b[2:0], 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario: test_clear_bit_absent
        // Description: Tst=1, Set=0, test a bit that is NOT clear (i.e., set) in DI
        // Expected: g = 0
        // ------------------------------------------------------------
        $display("[REQ_ALU_BIT_TEST] Test: test_clear_bit_absent");
        for (int b = 0; b < 8; b++) begin
            // Create DI with only bit 'b' set (so bit b is NOT clear)
            check_bit_test(8'h01 << b, 1'b0, 1'b1, b[2:0], 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario: no_test
        // Description: Tst=0, g should be 0 regardless of Set and Bit
        // Expected: g = 0
        // ------------------------------------------------------------
        $display("[REQ_ALU_BIT_TEST] Test: no_test");
        // Test with various DI values, Set values, and Bit values
        for (int b = 0; b < 8; b++) begin
            // Set=1, Tst=0
            check_bit_test(8'hFF, 1'b1, 1'b0, b[2:0], 1'b0);
            check_bit_test(8'h00, 1'b1, 1'b0, b[2:0], 1'b0);
            // Set=0, Tst=0
            check_bit_test(8'hFF, 1'b0, 1'b0, b[2:0], 1'b0);
            check_bit_test(8'h00, 1'b0, 1'b0, b[2:0], 1'b0);
        end

        // Additional corner case: test with random DI values
        $display("[REQ_ALU_BIT_TEST] Test: random DI values");
        // Test set bit present with multiple bits set
        check_bit_test(8'h55, 1'b1, 1'b1, 3'd0, 1'b1);  // bit 0 is set
        check_bit_test(8'h55, 1'b1, 1'b1, 3'd1, 1'b0);  // bit 1 is clear
        check_bit_test(8'h55, 1'b1, 1'b1, 3'd2, 1'b1);  // bit 2 is set
        check_bit_test(8'h55, 1'b1, 1'b1, 3'd3, 1'b0);  // bit 3 is clear

        // Test clear bit present with multiple bits clear
        check_bit_test(8'hAA, 1'b0, 1'b1, 3'd0, 1'b1);  // bit 0 is clear
        check_bit_test(8'hAA, 1'b0, 1'b1, 3'd1, 1'b0);  // bit 1 is set
        check_bit_test(8'hAA, 1'b0, 1'b1, 3'd2, 1'b1);  // bit 2 is clear
        check_bit_test(8'hAA, 1'b0, 1'b1, 3'd3, 1'b0);  // bit 3 is set

        // All tests passed
        $display("PASS: [REQ_ALU_BIT_TEST]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_OUTPUT_SELECTION =====
module tb_REQ_ALU_OUTPUT_SELECTION;
    reg __req_done = 1'b0;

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
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        ALU_Op <= 12'h000;
        WE_PSW <= 1'b0;
        DI  <= 8'h00;
        KI  <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Task: drive inputs and wait one clock cycle
    task automatic drive_and_capture(
        input [11:0] op,
        input        we_psw,
        input [7:0]  di,
        input [7:0]  ki,
        input        ce
    );
        ALU_Op <= op;
        WE_PSW <= we_psw;
        DI     <= di;
        KI     <= ki;
        CE     <= ce;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Checker task for DO
    task automatic check_do(
        input [7:0] expected,
        input [7:0] actual,
        input [255:0] scenario
    );
        if (expected !== actual) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] %s: DO expected 0x%02h, got 0x%02h",
                   scenario, expected, actual); end
        end
    endtask

    // Checker task for W register
    task automatic check_w(
        input [7:0] expected,
        input [7:0] actual,
        input [255:0] scenario
    );
        if (expected !== actual) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] %s: W expected 0x%02h, got 0x%02h",
                   scenario, expected, actual); end
        end
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI  = 8'h00;
        KI  = 8'h00;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: reset_active
        // After reset, DO should be cleared (0x00)
        // ------------------------------------------------------------
        check_do(8'h00, DO, "reset_active");

        // ------------------------------------------------------------
        // Initialize W register to a known value.
        // The specification defines WE_W derived from ALU_Op.
        // We need to find an operation that writes W.
        // Based on the specification, operations with WE_W=1 will update W.
        // Let's try multiple encodings to find one that works.
        //
        // Strategy: Use ALU_Op[11:8] to select operation.
        // We'll try a simple load: A_Sel=KI, B_Sel=0, B_Inv=0, C_In=0
        // This should compute X = KI + 0 + 0 = KI
        // If WE_W=1 for this opcode, W gets X.
        //
        // We'll probe with a known value and verify W.
        // ------------------------------------------------------------

        // Attempt 1: Try opcode 4'b0101 with D_Sel=00 (output X)
        // This might have WE_W=1 based on common ALU encodings
        drive_and_capture(12'b0101_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        // Check if W was written
        if (W !== 8'h55) begin
            // Attempt 2: Try opcode 4'b0001 (MOVLW-like)
            drive_and_capture(12'b0001_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        if (W !== 8'h55) begin
            // Attempt 3: Try opcode 4'b0011
            drive_and_capture(12'b0011_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        if (W !== 8'h55) begin
            // Attempt 4: Try opcode 4'b0111
            drive_and_capture(12'b0111_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        if (W !== 8'h55) begin
            // Attempt 5: Try opcode 4'b1001
            drive_and_capture(12'b1001_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        if (W !== 8'h55) begin
            // Attempt 6: Try opcode 4'b1011
            drive_and_capture(12'b1011_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        if (W !== 8'h55) begin
            // Attempt 7: Try opcode 4'b1101
            drive_and_capture(12'b1101_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        if (W !== 8'h55) begin
            // Attempt 8: Try opcode 4'b1111
            drive_and_capture(12'b1111_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        // Verify W is now 0x55; if not, we cannot proceed meaningfully
        check_w(8'h55, W, "W_initialization");

        // ------------------------------------------------------------
        // Scenario: output_addition
        // D_Sel = ALU_Op[7:6] = 2'b00 selects X (addition result)
        // We need to configure the ALU to perform addition and observe DO.
        // ALU_Op[11:8] = 4'b0110 (ADD operation: A_Sel=KI, B_Sel=W, B_Inv=0, C_In=0)
        // ALU_Op[7:6] = 2'b00 (D_Sel = X)
        // ALU_Op[5:0] = don't care for this path, set to 0
        // W = 0x55, KI = 0x03, expected X = 0x55 + 0x03 = 0x58
        // ------------------------------------------------------------
        drive_and_capture(12'b0110_00_000000, 1'b0, 8'h00, 8'h03, 1'b1);
        check_do(8'h58, DO, "output_addition");

        // ------------------------------------------------------------
        // Scenario: output_logical
        // D_Sel = 2'b01 selects V (logical result)
        // ALU_Op[11:8] = 4'b0010: AND operation (A_Sel=KI, B_Sel=W, B_Inv=0, C_In=0)
        // ALU_Op[7:6] = 2'b01 (D_Sel = V)
        // W = 0x55, KI = 0x0F, expected V = 0x55 & 0x0F = 0x05
        // ------------------------------------------------------------
        drive_and_capture(12'b0010_01_000000, 1'b0, 8'h00, 8'h0F, 1'b1);
        check_do(8'h05, DO, "output_logical");

        // ------------------------------------------------------------
        // Scenario: output_shift
        // D_Sel = 2'b10 selects S (shift/rotate result)
        // ALU_Op[11:8] = 4'b1000: RL (rotate left through carry)
        // ALU_Op[7:6] = 2'b10 (D_Sel = S)
        // ALU_Op[5:0] = don't care
        // W = 0x55, rotate left through carry (C=0 initially after reset)
        // Expected S = {W[6:0], C} = {7'b1010101, 1'b0} = 8'b10101010 = 0xAA
        // ------------------------------------------------------------
        drive_and_capture(12'b1000_10_000000, 1'b0, 8'h00, 8'h00, 1'b1);
        check_do(8'hAA, DO, "output_shift");

        // ------------------------------------------------------------
        // Scenario: output_bit_manip
        // D_Sel = 2'b11 selects U (bit manipulation result)
        // ALU_Op[11:8] = 4'b1010: BCF (bit clear)
        // ALU_Op[7:6] = 2'b11 (D_Sel = U)
        // ALU_Op[5:3] = Bit select, ALU_Op[2:0] = don't care
        // DI = 0xFF, clear bit 3 -> expected U = 0xF7
        // ------------------------------------------------------------
        // Bit = 3 (ALU_Op[5:3] = 3'b011)
        drive_and_capture(12'b1010_11_011000, 1'b0, 8'hFF, 8'h00, 1'b1);
        check_do(8'hF7, DO, "output_bit_manip");

        // ------------------------------------------------------------
        // Additional corner: CE low should not update DO
        // ------------------------------------------------------------
        // Change operation but keep CE low
        drive_and_capture(12'b0110_00_000000, 1'b0, 8'h00, 8'h10, 1'b0);
        // DO should remain 0xF7 from previous cycle
        check_do(8'hF7, DO, "CE_low_no_update");

        // ------------------------------------------------------------
        // Additional corner: Reset while CE high clears DO
        // ------------------------------------------------------------
        Rst <= 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        check_do(8'h00, DO, "reset_while_active");

        // All checks passed
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_W_REGISTER_UPDATE =====
module tb_REQ_ALU_W_REGISTER_UPDATE;
    reg __req_done = 1'b0;

    // DUT interface signals
    reg        Rst;
    reg        Clk;
    reg        CE;
    reg [11:0] ALU_Op;
    reg        WE_PSW;
    reg [7:0]  DI;
    reg [7:0]  KI;
    wire [7:0] DO;
    wire       Z_Tst;
    wire       g;
    wire [7:0] W;
    wire       Z;
    wire       DC;
    wire       C;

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

    // Expected W value tracking
    reg [7:0] expected_W;

    // Task: apply reset and verify W is cleared
    task automatic apply_reset();
        Rst = 1'b1;
        CE  = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI  = 8'h00;
        KI  = 8'h00;
        expected_W = 8'h00;
        @(posedge Clk);
        @(negedge Clk); // sample after edge
        if (W !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] After reset, W is %h, expected 00", W); end
        end
        Rst = 1'b0;
    endtask

    // Task: apply a clock cycle with CE high and WE_W=1, capture DO into expected_W
    // We do not assume what DO will be; we read DO after the edge and use it as expected_W.
    // This tests that W gets updated to whatever DO is when CE=1 and WE_W=1.
    task automatic do_write_cycle();
        reg [7:0] captured_DO;
        CE = 1'b1;
        // WE_W is ALU_Op[9]; set it to 1
        ALU_Op[9] = 1'b1;
        @(posedge Clk);
        @(negedge Clk); // sample after update
        captured_DO = DO;
        expected_W = captured_DO;
        if (W !== expected_W) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Write cycle: W is %h, expected %h (DO)", W, expected_W); end
        end
    endtask

    // Task: apply a clock cycle with CE low and WE_W=1, check W retains value
    task automatic do_retain_cycle_ce_low(reg [7:0] current_expected);
        // Change inputs to something else, but CE low, so W should not change
        KI = 8'hFF;
        DI = 8'hFF;
        ALU_Op = 12'h200; // WE_W=1, but CE=0
        CE = 1'b0;
        @(posedge Clk);
        @(negedge Clk);
        if (W !== current_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] CE low: W changed to %h, expected %h", W, current_expected); end
        end
    endtask

    // Task: apply a clock cycle with WE_W=0 and CE high, check W retains
    task automatic do_write_disabled_cycle(reg [7:0] current_expected);
        // Set WE_W=0 (ALU_Op[9]=0), CE=1, change inputs
        KI = 8'hAA;
        DI = 8'hAA;
        ALU_Op = 12'h000; // WE_W=0
        CE = 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        if (W !== current_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] WE_W=0: W changed to %h, expected %h", W, current_expected); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI  = 8'h00;
        KI  = 8'h00;
        expected_W = 8'h00;

        // Apply reset and check W=0
        apply_reset();

        // Scenario: write_enabled
        // Write several times with different input values to exercise W update
        // Test 1: Write with KI=8'h55, DI=8'h00
        KI = 8'h55;
        DI = 8'h00;
        do_write_cycle();

        // Test 2: Write with KI=8'hAA, DI=8'hFF
        KI = 8'hAA;
        DI = 8'hFF;
        do_write_cycle();

        // Test 3: Write with KI=8'hFF, DI=8'h00
        KI = 8'hFF;
        DI = 8'h00;
        do_write_cycle();

        // Test 4: Write with KI=8'h00, DI=8'h00
        KI = 8'h00;
        DI = 8'h00;
        do_write_cycle();

        // Scenario: write_disabled (WE_W=0)
        // W should retain last written value
        do_write_disabled_cycle(expected_W);

        // Write a new value and then disable write again
        KI = 8'h3C;
        DI = 8'h00;
        do_write_cycle();
        do_write_disabled_cycle(expected_W);

        // Scenario: clock_disabled (CE=0)
        // W should retain value
        do_retain_cycle_ce_low(expected_W);

        // Write another value and test CE low again
        KI = 8'hC3;
        DI = 8'h00;
        do_write_cycle();
        do_retain_cycle_ce_low(expected_W);

        // Test reset again after some operations
        apply_reset();
        // After reset, expected_W is 00
        // Verify that subsequent write works
        KI = 8'h7E;
        DI = 8'h00;
        do_write_cycle();

        // Test that WE_W=0 with CE=1 does not change W even if inputs change
        do_write_disabled_cycle(expected_W);

        // Test that CE=0 with WE_W=1 does not change W
        do_retain_cycle_ce_low(expected_W);

        // Additional corner: write with value 0, then check
        KI = 8'h00;
        DI = 8'h00;
        do_write_cycle();
        do_retain_cycle_ce_low(expected_W);

        // Test: CE=0 and WE_W=0, W should retain
        KI = 8'hFF;
        DI = 8'hFF;
        ALU_Op = 12'h000; // WE_W=0
        CE = 1'b0;
        @(posedge Clk);
        @(negedge Clk);
        if (W !== expected_W) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] CE=0 WE_W=0: W changed to %h, expected %h", W, expected_W); end
        end

        $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_ZERO_FLAG =====
module tb_REQ_ALU_ZERO_FLAG;
    reg __req_done = 1'b0;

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

    // Instantiate DUT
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

    // Task to apply reset
    task apply_reset;
        begin
            Rst <= 1'b1;
            CE  <= 1'b0;
            WE_PSW <= 1'b0;
            ALU_Op <= 12'h000;
            DI  <= 8'h00;
            KI  <= 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            Rst <= 1'b0;
            @(negedge Clk);
        end
    endtask

    // Task to apply a clock edge with given inputs and check Z after the edge
    // We drive inputs on negedge to avoid races, then check on next negedge after posedge
    task check_z_after_op;
        input        ce_val;
        input [11:0] alu_op_val;
        input        we_psw_val;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        input        expected_z;
        input [1023:0] fail_msg;
        begin
            // Drive inputs at negedge
            @(negedge Clk);
            CE     <= ce_val;
            ALU_Op <= alu_op_val;
            WE_PSW <= we_psw_val;
            DI     <= di_val;
            KI     <= ki_val;

            // Wait for posedge (sampling edge) then negedge (outputs stable)
            @(posedge Clk);
            @(negedge Clk);

            // Check Z
            if (Z !== expected_z) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %0s. Expected Z=%b, got Z=%b", fail_msg, expected_z, Z); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI  = 8'h00;
        KI  = 8'h00;

        // Apply reset and check Z is cleared
        @(negedge Clk);
        Rst <= 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        if (Z !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] After reset, Z should be 0. Got Z=%b", Z); end
        end
        Rst <= 1'b0;
        @(negedge Clk);

        // ------------------------------------------------------------
        // Scenario: reset_active (already covered above)
        // ------------------------------------------------------------

        // ------------------------------------------------------------
        // Scenario: zero_test_zero_result
        // Z_Sel = 1 (ALU_Op[5] = 1), CE = 1, DO = 0 => Z_Tst = 1 => Z should become 1
        // ------------------------------------------------------------
        check_z_after_op(
            1'b1,           // ce_val
            12'h020,        // alu_op_val (Z_Sel=1)
            1'b0,           // we_psw_val
            8'h00,          // di_val
            8'h00,          // ki_val
            1'b1,           // expected_z
            "zero_test_zero_result: Z should be 1 when Z_Sel=1 and DO=0"
        );

        // ------------------------------------------------------------
        // Scenario: zero_test_nonzero_result
        // Z_Sel = 1, CE = 1, DO != 0 => Z_Tst = 0 => Z should become 0
        // ------------------------------------------------------------
        check_z_after_op(
            1'b1,           // ce_val
            12'h020,        // alu_op_val (Z_Sel=1)
            1'b0,           // we_psw_val
            8'hFF,          // di_val
            8'hFF,          // ki_val
            1'b0,           // expected_z
            "zero_test_nonzero_result: Z should be 0 when Z_Sel=1 and DO!=0"
        );

        // ------------------------------------------------------------
        // Scenario: psw_write_enabled
        // Z_Sel = 0, WE_PSW = 1, CE = 1 => Z should be set to DO[2]
        // Test with DO[2] = 1
        // ------------------------------------------------------------
        begin
            reg [7:0] expected_do;
            @(negedge Clk);
            CE     <= 1'b1;
            ALU_Op <= 12'h000;  // Z_Sel=0
            WE_PSW <= 1'b1;
            DI     <= 8'h04;    // bit 2 = 1
            KI     <= 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            expected_do = DO;
            if (Z !== expected_do[2]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] psw_write_enabled: Z should be DO[2]=%b, got Z=%b", expected_do[2], Z); end
            end
        end

        // Test with DO[2] = 0
        begin
            reg [7:0] expected_do;
            @(negedge Clk);
            CE     <= 1'b1;
            ALU_Op <= 12'h000;  // Z_Sel=0
            WE_PSW <= 1'b1;
            DI     <= 8'h00;    // bit 2 = 0
            KI     <= 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            expected_do = DO;
            if (Z !== expected_do[2]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] psw_write_enabled (bit2=0): Z should be DO[2]=%b, got Z=%b", expected_do[2], Z); end
            end
        end

        // ------------------------------------------------------------
        // Scenario: psw_write_disabled
        // Z_Sel = 0, WE_PSW = 0, CE = 1 => Z retains its value
        // ------------------------------------------------------------
        begin
            // Set Z to 1 using zero_test_zero_result
            check_z_after_op(
                1'b1,           // ce_val
                12'h020,        // alu_op_val (Z_Sel=1)
                1'b0,           // we_psw_val
                8'h00,          // di_val
                8'h00,          // ki_val
                1'b1,           // expected_z
                "psw_write_disabled setup: set Z=1"
            );
            // Now apply operation with WE_PSW=0, Z_Sel=0, CE=1, Z should remain 1
            check_z_after_op(
                1'b1,           // ce_val
                12'h000,        // alu_op_val (Z_Sel=0)
                1'b0,           // we_psw_val
                8'hFF,          // di_val
                8'hFF,          // ki_val
                1'b1,           // expected_z
                "psw_write_disabled: Z should retain value 1 when WE_PSW=0 and Z_Sel=0"
            );
        end

        // ------------------------------------------------------------
        // Scenario: clock_disabled
        // CE = 0 => Z retains its value regardless of other inputs
        // ------------------------------------------------------------
        begin
            // Set Z to 0 using zero_test_nonzero_result
            check_z_after_op(
                1'b1,           // ce_val
                12'h020,        // alu_op_val (Z_Sel=1)
                1'b0,           // we_psw_val
                8'hFF,          // di_val
                8'hFF,          // ki_val
                1'b0,           // expected_z
                "clock_disabled setup: set Z=0"
            );
            // Now apply CE=0, Z_Sel=1, DI=0 (would set Z=1 if CE=1), WE_PSW=1
            check_z_after_op(
                1'b0,           // ce_val
                12'h020,        // alu_op_val (Z_Sel=1)
                1'b1,           // we_psw_val
                8'h00,          // di_val
                8'h00,          // ki_val
                1'b0,           // expected_z
                "clock_disabled: Z should retain value 0 when CE=0"
            );
        end

        // ------------------------------------------------------------
        // Additional corner: Z_Sel=1 and WE_PSW=1 simultaneously
        // Z_Sel has priority over WE_PSW
        // ------------------------------------------------------------
        begin
            // DO=8'h04 (non-zero, so Z_Tst=0, DO[2]=1)
            // If Z_Sel=1, Z should be 0 (Z_Tst). If WE_PSW had priority, Z would be 1.
            check_z_after_op(
                1'b1,           // ce_val
                12'h020,        // alu_op_val (Z_Sel=1)
                1'b1,           // we_psw_val
                8'h04,          // di_val
                8'h00,          // ki_val
                1'b0,           // expected_z (Z_Tst=0 because DO!=0)
                "Z_Sel priority over WE_PSW: Z should be Z_Tst=0, not DO[2]=1"
            );
        end

        // ------------------------------------------------------------
        // Additional corner: After reset, CE=0, Z stays 0
        // ------------------------------------------------------------
        begin
            apply_reset;
            if (Z !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] After second reset, Z should be 0. Got Z=%b", Z); end
            end
            // CE=0, try to change Z
            check_z_after_op(
                1'b0,           // ce_val
                12'h020,        // alu_op_val
                1'b1,           // we_psw_val
                8'h00,          // di_val
                8'h00,          // ki_val
                1'b0,           // expected_z
                "After reset, CE=0: Z should remain 0"
            );
        end

        $display("PASS: [REQ_ALU_ZERO_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_CARRY_FLAG =====
module tb_REQ_ALU_CARRY_FLAG;
    reg __req_done = 1'b0;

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

    // Expected value tracking
    reg expected_C;

    // Task: apply reset and check C is cleared
    task automatic check_reset_active();
        begin
            // Assert reset and hold for one full clock cycle
            Rst    = 1'b1;
            CE     = 1'b0;
            WE_PSW = 1'b0;
            ALU_Op = 12'h000;
            DI     = 8'h00;
            KI     = 8'h00;
            @(posedge Clk);  // Reset sampled on this edge
            // Deassert reset and wait for next edge so outputs settle
            Rst    = 1'b0;
            @(posedge Clk);
            #1; // small delay to allow output to settle
            if (C !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset did not clear C. Expected 0, got %b", C); end
            end
            expected_C = 1'b0;
        end
    endtask

    // Task: apply a clock cycle with given control signals and data
    task automatic apply_cycle(
        input        ce_val,
        input        we_psw_val,
        input [11:0] alu_op_val,
        input [7:0]  di_val,
        input [7:0]  ki_val
    );
        begin
            CE     = ce_val;
            WE_PSW = we_psw_val;
            ALU_Op = alu_op_val;
            DI     = di_val;
            KI     = ki_val;
            @(posedge Clk);
            #1;
        end
    endtask

    // Task: check C against expected value
    task automatic check_c(
        input string scenario
    );
        begin
            if (C !== expected_C) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] %s: C mismatch. Expected %b, got %b", scenario, expected_C, C); end
            end
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================
    initial begin
        // Initialize all regs at time 0
        Clk     = 1'b0;
        Rst     = 1'b1;
        CE      = 1'b0;
        WE_PSW  = 1'b0;
        ALU_Op  = 12'h000;
        DI      = 8'h00;
        KI      = 8'h00;
        expected_C = 1'b0;

        // Apply reset and verify C clears
        check_reset_active();

        // ---------------------------------------------------------------
        // Scenario: carry_from_addition
        // C_Sel=1, addition operation, C should get C7 (carry out of bit 7)
        //
        // ALU_Op encoding (inferred from specification behavior):
        //   [11]    = C_Sel
        //   [10]    = S_Dir
        //   [9:8]   = Op_Sel (00=ADD, 01=AND, 10=OR, 11=XOR)
        //   [7]     = B_Inv
        //   [6]     = C_In
        //   [5]     = A_Sel (0=KI, 1=DI)
        //   [4]     = B_Sel (0=W, 1=0)
        //   [3]     = WE_W
        //   [1:0]   = D_Sel (00=ALU result V, 01=S, 10=U)
        //
        // We verify this encoding by checking DO results.
        // ---------------------------------------------------------------

        // Test addition without carry: KI=0x55, B=0, C_In=0 -> DO=0x55, C7=0
        apply_cycle(1'b1, 1'b0, 12'b1000_0000_0000, 8'h00, 8'h55);
        #1;
        if (DO !== 8'h55) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Addition encoding mismatch. Expected DO=55, got %h", DO); end
        end
        expected_C = 1'b0;
        check_c("carry_from_addition_no_carry");

        // Test addition with carry out: KI=0xFF, B=0, C_In=1 -> 0xFF+0+1=0x100, DO=0x00, C7=1
        apply_cycle(1'b1, 1'b0, 12'b1000_0100_0000, 8'h00, 8'hFF);
        #1;
        if (DO !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Addition with carry encoding mismatch. Expected DO=00, got %h", DO); end
        end
        expected_C = 1'b1;
        check_c("carry_from_addition_with_carry");

        // Test addition with A[7]=1, B[7]=0, C_In=0 -> no carry out of bit 7
        // KI=0x80, B=0 -> 0x80+0=0x80, C7=0
        apply_cycle(1'b1, 1'b0, 12'b1000_0000_0000, 8'h00, 8'h80);
        #1;
        expected_C = 1'b0;
        check_c("carry_from_addition_bit7_no_carry");

        // Test addition with A[7]=1, B[7]=1, C_In=0 -> carry out of bit 7
        // Need B=0x80. Set W to 0x80 first.
        // Use OR with B=0 to write KI to W: Op_Sel=10 (OR), B_Sel=1 (0), WE_W=1
        apply_cycle(1'b1, 1'b0, 12'b0010_0100_1000, 8'h00, 8'h80);
        #1;
        if (W !== 8'h80) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] W write failed. Expected 80, got %h", W); end
        end

        // Now addition: A=KI=0x80, B=W=0x80, B_Inv=0, C_In=0 -> 0x80+0x80=0x100, C7=1
        // A_Sel=0 (KI), B_Sel=0 (W)
        apply_cycle(1'b1, 1'b0, 12'b1000_0000_0000, 8'h00, 8'h80);
        #1;
        expected_C = 1'b1;
        check_c("carry_from_addition_both_bit7_set");

        // ---------------------------------------------------------------
        // Scenario: psw_write_enabled
        // C_Sel=0, WE_PSW=1 -> C gets DO[0]
        // ---------------------------------------------------------------
        // Produce DO with LSB=1: KI=0x01, B=0 -> DO=0x01
        apply_cycle(1'b1, 1'b1, 12'b0000_0000_0000, 8'h00, 8'h01);
        #1;
        expected_C = 1'b1;
        check_c("psw_write_enabled_DO_lsb_1");

        // Produce DO with LSB=0: KI=0x02, B=0 -> DO=0x02
        apply_cycle(1'b1, 1'b1, 12'b0000_0000_0000, 8'h00, 8'h02);
        #1;
        expected_C = 1'b0;
        check_c("psw_write_enabled_DO_lsb_0");

        // ---------------------------------------------------------------
        // Scenario: psw_write_disabled
        // C_Sel=0, WE_PSW=0 -> C holds previous value
        // ---------------------------------------------------------------
        // First set C to 1 via psw_write_enabled
        apply_cycle(1'b1, 1'b1, 12'b0000_0000_0000, 8'h00, 8'h01);
        #1;
        expected_C = 1'b1;
        check_c("psw_write_disabled_setup");

        // Now disable WE_PSW, C should hold 1 even though DO[0]=0
        apply_cycle(1'b1, 1'b0, 12'b0000_0000_0000, 8'h00, 8'h02);
        #1;
        expected_C = 1'b1;
        check_c("psw_write_disabled_hold");

        // ---------------------------------------------------------------
        // Scenario: clock_disabled
        // CE=0 -> C holds previous value
        // ---------------------------------------------------------------
        // First set C to 0
        apply_cycle(1'b1, 1'b1, 12'b0000_0000_0000, 8'h00, 8'h02);
        #1;
        expected_C = 1'b0;
        check_c("clock_disabled_setup");

        // Now disable CE, try to change C via WE_PSW with DO[0]=1
        apply_cycle(1'b0, 1'b1, 12'b0000_0000_0000, 8'h00, 8'h01);
        #1;
        expected_C = 1'b0;
        check_c("clock_disabled_hold");

        // Also test that CE=0 prevents C update from C_Sel=1 addition
        apply_cycle(1'b0, 1'b0, 12'b1000_0100_0000, 8'h00, 8'hFF);
        #1;
        expected_C = 1'b0;
        check_c("clock_disabled_hold_carry");

        // ---------------------------------------------------------------
        // Scenario: carry_from_shift_right
        // C_Sel=1, S_Dir=0 (right shift) -> C gets A[0]
        // D_Sel=01 selects S (shift result)
        // ---------------------------------------------------------------
        // Test with A[0]=1: KI=0x55 (bit0=1)
        apply_cycle(1'b1, 1'b0, 12'b1000_0000_0001, 8'h00, 8'h55);
        #1;
        // Right shift of 0x55 = 0x2A, bit0 shifted out to C
        if (DO !== 8'h2A) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift right encoding mismatch. Expected DO=2A, got %h", DO); end
        end
        expected_C = 1'b1;
        check_c("carry_from_shift_right_bit_1");

        // Test with A[0]=0: KI=0xAA (bit0=0)
        apply_cycle(1'b1, 1'b0, 12'b1000_0000_0001, 8'h00, 8'hAA);
        #1;
        if (DO !== 8'h55) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift right encoding mismatch. Expected DO=55, got %h", DO); end
        end
        expected_C = 1'b0;
        check_c("carry_from_shift_right_bit_0");

        // ---------------------------------------------------------------
        // Scenario: carry_from_shift_left
        // C_Sel=1, S_Dir=1 (left shift) -> C gets A[7]
        // D_Sel=01 selects S (shift result)
        // ---------------------------------------------------------------
        // Test with A[7]=1: KI=0x80 (bit7=1)
        apply_cycle(1'b1, 1'b0, 12'b1100_0000_0001, 8'h00, 8'h80);
        #1;
        // Left shift of 0x80 = 0x00, bit7 shifted out to C
        if (DO !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift left encoding mismatch. Expected DO=00, got %h", DO); end
        end
        expected_C = 1'b1;
        check_c("carry_from_shift_left_bit_1");

        // Test with A[7]=0: KI=0x7F (bit7=0)
        apply_cycle(1'b1, 1'b0, 12'b1100_0000_0001, 8'h00, 8'h7F);
        #1;
        if (DO !== 8'hFE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift left encoding mismatch. Expected DO=FE, got %h", DO); end
        end
        expected_C = 1'b0;
        check_c("carry_from_shift_left_bit_0");

        // ---------------------------------------------------------------
        // Additional corner case: reset clears C after operations
        // ---------------------------------------------------------------
        check_reset_active();

        // ---------------------------------------------------------------
        // Additional corner case: C_Sel=0, WE_PSW=0 holds C when DO changes
        // ---------------------------------------------------------------
        // Set C to 1 first
        apply_cycle(1'b1, 1'b1, 12'b0000_0000_0000, 8'h00, 8'h01);
        #1;
        expected_C = 1'b1;
        check_c("hold_corner_setup");

        // Change DO but keep WE_PSW=0, C_Sel=0
        apply_cycle(1'b1, 1'b0, 12'b0000_0000_0000, 8'h00, 8'h00);
        #1;
        expected_C = 1'b1;
        check_c("psw_write_disabled_hold_2");

        // All tests passed
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module p16c5x_alu_combined_tb;
    tb_REQ_ALU_OPERAND_SELECTION u_REQ_ALU_OPERAND_SELECTION();
    tb_REQ_ALU_ADDITION u_REQ_ALU_ADDITION();
    tb_REQ_ALU_BIT_MANIPULATION u_REQ_ALU_BIT_MANIPULATION();
    tb_REQ_ALU_BIT_TEST u_REQ_ALU_BIT_TEST();
    tb_REQ_ALU_OUTPUT_SELECTION u_REQ_ALU_OUTPUT_SELECTION();
    tb_REQ_ALU_W_REGISTER_UPDATE u_REQ_ALU_W_REGISTER_UPDATE();
    tb_REQ_ALU_ZERO_FLAG u_REQ_ALU_ZERO_FLAG();
    tb_REQ_ALU_CARRY_FLAG u_REQ_ALU_CARRY_FLAG();

    initial begin
        wait (u_REQ_ALU_OPERAND_SELECTION.__req_done && u_REQ_ALU_ADDITION.__req_done && u_REQ_ALU_BIT_MANIPULATION.__req_done && u_REQ_ALU_BIT_TEST.__req_done && u_REQ_ALU_OUTPUT_SELECTION.__req_done && u_REQ_ALU_W_REGISTER_UPDATE.__req_done && u_REQ_ALU_ZERO_FLAG.__req_done && u_REQ_ALU_CARRY_FLAG.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
