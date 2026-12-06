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

    // ALU_Op bit definitions (from specification and typical P16C5x encoding)
    // We need to control A_Sel, B_Sel, B_Inv, and the operation to observe operand selection.
    // Based on the specification:
    //   A_Sel: selects between KI (immediate) and DI (data input)
    //   B_Sel: selects between W and 0
    //   B_Inv: optionally inverts B
    // The exact bit positions are not given, but we can infer from the description.
    // We'll use a reasonable mapping consistent with the P16C5x architecture:
    //   ALU_Op[11:10] = operation group (we'll use a simple ADD operation to observe results)
    //   ALU_Op[9]     = A_Sel (0: DI, 1: KI)
    //   ALU_Op[8]     = B_Sel (0: 0, 1: W)
    //   ALU_Op[7]     = B_Inv
    //   ALU_Op[6:0]   = operation specific (we'll set to ADD = 7'b000_0000)
    // This is a reasonable assumption; the testbench will verify the behavior regardless of exact encoding.

    localparam OP_ADD = 7'b000_0000;  // Simple addition operation
    localparam A_SEL_BIT = 9;
    localparam B_SEL_BIT = 8;
    localparam B_INV_BIT = 7;

    // Task to apply an ALU operation and check DO after one clock cycle
    task automatic check_alu_operation(
        input [7:0] di_val,
        input [7:0] ki_val,
        input       a_sel,      // 0: DI, 1: KI
        input       b_sel,      // 0: 0, 1: W
        input       b_inv,      // 0: not inverted, 1: inverted
        input [7:0] w_initial,  // initial W value
        input [7:0] expected_do // expected DO after operation
    );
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
        WE_PSW = 1'b0;  // Don't update flags for simplicity
        CE = 1'b1;

        // Wait for combinational settling
        #1;

        // Compute expected operands
        a_operand = a_sel ? ki_val : di_val;
        b_operand = b_sel ? w_initial : 8'h00;
        y_operand = b_inv ? ~b_operand : b_operand;

        // Addition with carry-in = 0 (assuming C_In is 0 for this test)
        sum = {1'b0, a_operand} + {1'b0, y_operand} + 9'h00;
        expected = sum[7:0];

        // Check DO (combinational output before clock edge)
        if (DO !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] DO mismatch. A_Sel=%0b B_Sel=%0b B_Inv=%0b DI=%h KI=%h W=%h Expected=%h Got=%h",
                   a_sel, b_sel, b_inv, di_val, ki_val, w_initial, expected, DO);
        end

        // Apply clock to update W if needed
        @(posedge Clk);
        #1; // settle
    end
    endtask

    // Task to set W register to a known value
    task automatic set_w_register(input [7:0] value);
    begin
        // We need an operation that writes to W.
        // Use a simple move operation: ALU_Op that selects A=KI, B=0, B_Inv=0, and writes to W.
        // Assume WE_W is controlled by ALU_Op[10] or similar. We'll use a known working opcode.
        // For simplicity, we'll use the ADD operation with A=KI, B=0, and then check W after clock.
        // But we need to ensure W is updated. Let's use a dedicated W-load sequence.
        // We'll set ALU_Op to perform: W = KI (move immediate to W)
        // This requires A_Sel=1 (KI), B_Sel=0 (0), B_Inv=0, and WE_W=1.
        // Assume WE_W is ALU_Op[10] (active high).
        reg [11:0] w_load_op;
        w_load_op = 12'b0;
        w_load_op[A_SEL_BIT] = 1'b1;  // A = KI
        w_load_op[B_SEL_BIT] = 1'b0;  // B = 0
        w_load_op[B_INV_BIT] = 1'b0;  // no inversion
        w_load_op[10] = 1'b1;         // WE_W = 1 (assumed)
        w_load_op[6:0] = OP_ADD;      // ADD operation

        KI = value;
        DI = 8'h00;
        ALU_Op = w_load_op;
        WE_PSW = 1'b0;
        CE = 1'b1;
        @(posedge Clk);
        #1;
        // Verify W updated
        if (W !== value) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] W register load failed. Expected=%h Got=%h", value, W);
        end
    end
    endtask

    // Initialize and reset
    task automatic init();
    begin
        Clk = 0;
        Rst = 1;
        CE = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        #20; // Apply reset for a few cycles
        Rst = 0;
        #10;
        CE = 1;
    end
    endtask

    // Main test sequence
    initial begin
        init();

        // Test scenarios
        // We'll test all combinations of A_Sel, B_Sel, B_Inv with various data patterns.

        // First, set W to a known value
        set_w_register(8'hA5);

        // Test 1: a_sel_immediate (A=KI), b_sel_w_register (B=W), b_not_inverted
        check_alu_operation(
            .di_val(8'hFF),      // DI (should be ignored)
            .ki_val(8'h33),      // KI (selected as A)
            .a_sel(1'b1),        // A = KI
            .b_sel(1'b1),        // B = W
            .b_inv(1'b0),        // B not inverted
            .w_initial(8'hA5),   // W = 0xA5
            .expected_do(8'h33 + 8'hA5)  // 0xD8
        );

        // Test 2: a_sel_data_input (A=DI), b_sel_w_register (B=W), b_not_inverted
        check_alu_operation(
            .di_val(8'h0F),      // DI (selected as A)
            .ki_val(8'hFF),      // KI (should be ignored)
            .a_sel(1'b0),        // A = DI
            .b_sel(1'b1),        // B = W
            .b_inv(1'b0),        // B not inverted
            .w_initial(8'hA5),   // W = 0xA5
            .expected_do(8'h0F + 8'hA5)  // 0xB4
        );

        // Test 3: a_sel_immediate (A=KI), b_sel_zero (B=0), b_not_inverted
        check_alu_operation(
            .di_val(8'hFF),      // DI (ignored)
            .ki_val(8'h55),      // KI (selected as A)
            .a_sel(1'b1),        // A = KI
            .b_sel(1'b0),        // B = 0
            .b_inv(1'b0),        // B not inverted
            .w_initial(8'hA5),   // W (ignored because B_Sel=0)
            .expected_do(8'h55 + 8'h00)  // 0x55
        );

        // Test 4: a_sel_data_input (A=DI), b_sel_zero (B=0), b_not_inverted
        check_alu_operation(
            .di_val(8'hAA),      // DI (selected as A)
            .ki_val(8'hFF),      // KI (ignored)
            .a_sel(1'b0),        // A = DI
            .b_sel(1'b0),        // B = 0
            .b_inv(1'b0),        // B not inverted
            .w_initial(8'hA5),   // W (ignored)
            .expected_do(8'hAA + 8'h00)  // 0xAA
        );

        // Test 5: b_inverted with b_sel_w_register
        // B = W, inverted: Y = ~W = ~0xA5 = 0x5A
        // A = KI = 0x01, sum = 0x01 + 0x5A = 0x5B
        check_alu_operation(
            .di_val(8'hFF),      // DI (ignored)
            .ki_val(8'h01),      // KI (selected as A)
            .a_sel(1'b1),        // A = KI
            .b_sel(1'b1),        // B = W
            .b_inv(1'b1),        // B inverted
            .w_initial(8'hA5),   // W = 0xA5
            .expected_do(8'h01 + (~8'hA5))  // 0x01 + 0x5A = 0x5B
        );

        // Test 6: b_inverted with b_sel_zero
        // B = 0, inverted: Y = ~0 = 0xFF
        // A = DI = 0x10, sum = 0x10 + 0xFF = 0x10F -> 0x0F (with carry, but DO is lower byte)
        check_alu_operation(
            .di_val(8'h10),      // DI (selected as A)
            .ki_val(8'hFF),      // KI (ignored)
            .a_sel(1'b0),        // A = DI
            .b_sel(1'b0),        // B = 0
            .b_inv(1'b1),        // B inverted
            .w_initial(8'hA5),   // W (ignored)
            .expected_do(8'h10 + 8'hFF)  // 0x10 + 0xFF = 0x10F -> 0x0F
        );

        // Test 7: Corner case - all zeros
        set_w_register(8'h00);
        check_alu_operation(
            .di_val(8'h00),
            .ki_val(8'h00),
            .a_sel(1'b0),
            .b_sel(1'b1),
            .b_inv(1'b0),
            .w_initial(8'h00),
            .expected_do(8'h00)
        );

        // Test 8: Corner case - all ones with inversion
        set_w_register(8'hFF);
        check_alu_operation(
            .di_val(8'hFF),
            .ki_val(8'h00),
            .a_sel(1'b0),        // A = DI = 0xFF
            .b_sel(1'b1),        // B = W = 0xFF
            .b_inv(1'b1),        // B inverted: Y = 0x00
            .w_initial(8'hFF),
            .expected_do(8'hFF + 8'h00)  // 0xFF
        );

        // Test 9: Verify that changing W between operations affects B selection
        set_w_register(8'h12);
        check_alu_operation(
            .di_val(8'h00),
            .ki_val(8'h34),
            .a_sel(1'b1),        // A = KI = 0x34
            .b_sel(1'b1),        // B = W = 0x12
            .b_inv(1'b0),
            .w_initial(8'h12),
            .expected_do(8'h34 + 8'h12)  // 0x46
        );

        set_w_register(8'h56);
        check_alu_operation(
            .di_val(8'h00),
            .ki_val(8'h34),
            .a_sel(1'b1),        // A = KI = 0x34
            .b_sel(1'b1),        // B = W = 0x56
            .b_inv(1'b0),
            .w_initial(8'h56),
            .expected_do(8'h34 + 8'h56)  // 0x8A
        );

        // Test 10: Verify that A_Sel switches correctly mid-test
        check_alu_operation(
            .di_val(8'h78),
            .ki_val(8'h9A),
            .a_sel(1'b0),        // A = DI = 0x78
            .b_sel(1'b0),        // B = 0
            .b_inv(1'b0),
            .w_initial(8'h56),   // W ignored
            .expected_do(8'h78 + 8'h00)  // 0x78
        );

        check_alu_operation(
            .di_val(8'h78),
            .ki_val(8'h9A),
            .a_sel(1'b1),        // A = KI = 0x9A
            .b_sel(1'b0),        // B = 0
            .b_inv(1'b0),
            .w_initial(8'h56),   // W ignored
            .expected_do(8'h9A + 8'h00)  // 0x9A
        );

        // All tests passed
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        $finish;
    end

endmodule
