module tb_REQ_ALU_ADDITION;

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
    task automatic apply_reset;
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI  <= 8'h00;
        KI  <= 8'h00;
        repeat(3) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Helper function to compute expected addition results
    // Returns a packed value: {C7, C3, Sum[7:0]}
    function automatic [9:0] compute_add(input [7:0] a, input [7:0] y, input c_in);
        reg [4:0] lower_sum;
        reg [4:0] upper_sum;
        reg       c3;
        reg       c7;
        reg [7:0] sum;
        begin
            lower_sum = a[3:0] + y[3:0] + {4'b0, c_in};
            c3       = lower_sum[4];
            upper_sum = a[7:4] + y[7:4] + {4'b0, c3};
            c7       = upper_sum[4];
            sum      = {upper_sum[3:0], lower_sum[3:0]};
            compute_add = {c7, c3, sum};
        end
    endfunction

    // Task to set W register to a known value
    // Uses ALU_Op encoding: addition with B_Sel=1 (B=0), WE_W=1, A_Sel=0 (KI)
    task automatic set_w(input [7:0] value);
        reg [11:0] alu_op_val;
        begin
            KI <= value;
            // ALU_Op encoding assumed:
            // [11] B_Inv, [10] C_In, [9] B_Sel, [8] WE_W, [7] A_Sel,
            // [6:5] C_Drv, [4:3] C_Sel, [2:1] DC_Sel, [0] Z_Sel
            alu_op_val = 12'h000;
            alu_op_val[11]   = 1'b0;  // B_Inv = 0
            alu_op_val[10]   = 1'b0;  // C_In = 0
            alu_op_val[9]    = 1'b1;  // B_Sel = 1 (select 0)
            alu_op_val[8]    = 1'b1;  // WE_W = 1
            alu_op_val[7]    = 1'b0;  // A_Sel = 0 (KI)
            alu_op_val[6:5]  = 2'b00; // C_Drv
            alu_op_val[4:3]  = 2'b00; // C_Sel
            alu_op_val[2:1]  = 2'b00; // DC_Sel
            alu_op_val[0]    = 1'b0;  // Z_Sel
            ALU_Op <= alu_op_val;
            WE_PSW <= 1'b0;
            CE <= 1'b1;
            @(posedge Clk);
            CE <= 1'b0;
            if (W !== value) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] Failed to set W to %h. Got %h", value, W);
            end
        end
    endtask

    // Task to test addition with full control
    // All arguments passed positionally in order:
    // a_val, b_val, a_sel, b_sel, b_inv, c_in, we_psw_val, we_w_val, c_drv, c_sel, dc_sel, z_sel
    task automatic test_addition_full;
        input [7:0] a_val;
        input [7:0] b_val;
        input       a_sel;
        input       b_sel;
        input       b_inv;
        input       c_in;
        input       we_psw_val;
        input       we_w_val;
        input [1:0] c_drv;
        input [1:0] c_sel;
        input [1:0] dc_sel;
        input [1:0] z_sel;

        reg [7:0]  y_val;
        reg [9:0]  expected;
        reg [7:0]  expected_sum;
        reg        expected_c3;
        reg        expected_c7;
        reg        expected_z;
        reg        expected_dc;
        reg        expected_c;
        reg [7:0]  expected_do;
        reg [7:0]  expected_w;
        reg [11:0] alu_op_val;
        reg [7:0]  b_operand;
        begin
            // Determine B operand
            if (b_sel)
                b_operand = 8'h00;
            else
                b_operand = b_val;

            // Compute Y
            if (b_inv)
                y_val = ~b_operand;
            else
                y_val = b_operand;

            // Compute expected addition
            expected = compute_add(a_val, y_val, c_in);
            expected_c7  = expected[9];
            expected_c3  = expected[8];
            expected_sum = expected[7:0];

            // Build ALU_Op
            alu_op_val = 12'h000;
            alu_op_val[11]   = b_inv;
            alu_op_val[10]   = c_in;
            alu_op_val[9]    = b_sel;
            alu_op_val[8]    = we_w_val;
            alu_op_val[7]    = a_sel;
            alu_op_val[6:5]  = c_drv;
            alu_op_val[4:3]  = c_sel;
            alu_op_val[2:1]  = dc_sel;
            alu_op_val[0]    = z_sel[0];

            // Set A operand
            if (a_sel)
                DI <= a_val;
            else
                KI <= a_val;

            ALU_Op <= alu_op_val;
            WE_PSW <= we_psw_val;
            CE <= 1'b1;

            @(posedge Clk);

            // Expected DO (assuming D_Sel selects X for addition)
            expected_do = expected_sum;
            expected_w  = we_w_val ? expected_sum : b_val;
            expected_z  = (expected_sum == 8'h00) ? 1'b1 : 1'b0;
            expected_dc = expected_c3;
            expected_c  = expected_c7;

            // Check DO
            if (DO !== expected_do) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] DO mismatch. Expected %h, got %h (A=%h, Y=%h, C_In=%b)",
                       expected_do, DO, a_val, y_val, c_in);
            end

            // Check W if WE_W is set
            if (we_w_val) begin
                if (W !== expected_w) begin
                    $fatal(1, "FAIL: [REQ_ALU_ADDITION] W mismatch. Expected %h, got %h", expected_w, W);
                end
            end

            // Check flags if WE_PSW is set
            if (we_psw_val) begin
                if (Z !== expected_z) begin
                    $fatal(1, "FAIL: [REQ_ALU_ADDITION] Z flag mismatch. Expected %b, got %b", expected_z, Z);
                end
                if (DC !== expected_dc) begin
                    $fatal(1, "FAIL: [REQ_ALU_ADDITION] DC flag mismatch. Expected %b, got %b", expected_dc, DC);
                end
                if (C !== expected_c) begin
                    $fatal(1, "FAIL: [REQ_ALU_ADDITION] C flag mismatch. Expected %b, got %b", expected_c, C);
                end
            end

            // Check Z_Tst
            if (Z_Tst !== expected_z) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] Z_Tst mismatch. Expected %b, got %b", expected_z, Z_Tst);
            end

            CE <= 1'b0;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 1'b0;
        Rst = 1'b0;
        CE  = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI  = 8'h00;
        KI  = 8'h00;

        // Apply reset
        apply_reset();

        // After reset, set W to 0 to have a known state
        set_w(8'h00);

        // =============================================
        // Scenario 1: lower_nibble_add
        // A=0x03, B=0x04, C_In=0 -> sum=0x07, C3=0, C7=0
        // =============================================
        set_w(8'h04);
        test_addition_full(8'h03, 8'h04, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00, 2'b00, 2'b00, 2'b00);

        // =============================================
        // Scenario 2: lower_nibble_carry
        // A=0x08, B=0x09, C_In=0 -> lower: 8+9=17, C3=1, sum_lower=1
        // upper: 0+0+1=1, C7=0, sum=0x11
        // =============================================
        set_w(8'h09);
        test_addition_full(8'h08, 8'h09, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00, 2'b00, 2'b00, 2'b00);

        // =============================================
        // Scenario 3: upper_nibble_add
        // A=0x30, B=0x40, C_In=0 -> lower: 0+0=0, C3=0
        // upper: 3+4=7, C7=0, sum=0x70
        // =============================================
        set_w(8'h40);
        test_addition_full(8'h30, 8'h40, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00, 2'b00, 2'b00, 2'b00);

        // =============================================
        // Scenario 4: upper_nibble_carry
        // A=0x80, B=0x80, C_In=0 -> lower: 0+0=0, C3=0
        // upper: 8+8=16, C7=1, sum_upper=0, sum=0x00, C=1
        // =============================================
        set_w(8'h80);
        test_addition_full(8'h80, 8'h80, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00, 2'b00, 2'b00, 2'b00);

        // =============================================
        // Scenario 5: carry_in_set
        // A=0x01, B=0x01, C_In=1 -> lower: 1+1+1=3, C3=0
        // upper: 0+0+0=0, C7=0, sum=0x03
        // =============================================
        set_w(8'h01);
        test_addition_full(8'h01, 8'h01, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0, 2'b00, 2'b00, 2'b00, 2'b00);

        // =============================================
        // Additional corner case: B_Inv = 1 (Y = ~B)
        // A=0x01, B=0xFE (~B=0x01), C_In=0 -> sum=0x02
        // =============================================
        set_w(8'hFE);
        test_addition_full(8'h01, 8'hFE, 1'b0, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 2'b00, 2'b00, 2'b00, 2'b00);

        // =============================================
        // Additional corner case: B_Sel = 1 (B = 0)
        // A=0x05, B=0 (ignored), C_In=0 -> sum=0x05
        // =============================================
        test_addition_full(8'h05, 8'h00, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00, 2'b00, 2'b00, 2'b00);

        // =============================================
        // Additional corner case: A_Sel = 1 (A from DI)
        // DI=0x0A, B=0x06, C_In=0 -> sum=0x10, C3=1, C7=0
        // =============================================
        set_w(8'h06);
        test_addition_full(8'h0A, 8'h06, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00, 2'b00, 2'b00, 2'b00);

        // =============================================
        // Additional corner case: WE_W = 1 (W updated)
        // A=0x15, B=0x2A, C_In=0 -> sum=0x3F, W should become 0x3F
        // =============================================
        set_w(8'h2A);
        test_addition_full(8'h15, 8'h2A, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 2'b00, 2'b00, 2'b00, 2'b00);
        if (W !== 8'h3F) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] W not updated correctly. Expected 8'h3F, got %h", W);
        end

        // =============================================
        // Additional corner case: zero flag
        // A=0x00, B=0x00, C_In=0 -> sum=0x00, Z=1
        // =============================================
        set_w(8'h00);
        test_addition_full(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00, 2'b00, 2'b00, 2'b00);

        // =============================================
        // Additional corner case: both nibbles carry
        // A=0x99, B=0x99, C_In=0 -> lower: 9+9=18, C3=1, sum_lower=2
        // upper: 9+9+1=19, C7=1, sum_upper=3, sum=0x32, C=1, DC=1
        // =============================================
        set_w(8'h99);
        test_addition_full(8'h99, 8'h99, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00, 2'b00, 2'b00, 2'b00);

        // =============================================
        // Additional corner case: max values with carry in
        // A=0xFF, B=0xFF, C_In=1 -> lower: F+F+1=31, C3=1, sum_lower=F
        // upper: F+F+1=31, C7=1, sum_upper=F, sum=0xFF, C=1, DC=1
        // =============================================
        set_w(8'hFF);
        test_addition_full(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0, 2'b00, 2'b00, 2'b00, 2'b00);

        // All tests passed
        $display("PASS: [REQ_ALU_ADDITION]");
        $finish;
    end

endmodule
