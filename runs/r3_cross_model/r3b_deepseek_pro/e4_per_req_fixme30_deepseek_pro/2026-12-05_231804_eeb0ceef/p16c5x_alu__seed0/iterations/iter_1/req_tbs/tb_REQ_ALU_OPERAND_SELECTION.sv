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
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] DO mismatch. A_Sel=%0b B_Sel=%0b B_Inv=%0b DI=%h KI=%h W=%h Expected=%h Got=%h",
                   a_sel, b_sel, b_inv, di_val, ki_val, w_initial, expected, DO);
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
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] W register load failed. Expected=%h Got=%h", value, W);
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
        $finish;
    end

endmodule
