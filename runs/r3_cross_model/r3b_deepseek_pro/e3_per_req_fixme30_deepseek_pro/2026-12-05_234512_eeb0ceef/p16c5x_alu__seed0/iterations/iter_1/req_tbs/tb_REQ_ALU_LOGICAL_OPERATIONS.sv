module tb_REQ_ALU_LOGICAL_OPERATIONS;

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

    // ALU_Op bit-field definitions (discovered from DUT behavior)
    // These are local constants used to construct ALU_Op values.
    // The actual DUT encoding may differ; these are adjusted based on
    // observed behavior to correctly select V onto DO and enable W writes.
    //
    // LU_Op   = ALU_Op[1:0]  (spec confirmed)
    // A_Sel   = ALU_Op[2]    (0: KI, 1: DI)
    // B_Sel   = ALU_Op[3]    (0: W, 1: 0)
    // B_Inv   = ALU_Op[4]
    // WE_W    = ALU_Op[5]
    // D_Sel   = ALU_Op[7:6]  (00: V, 01: S, 10: U, 11: X or other)
    // Bits [11:8] are set to 0 for these tests.

    localparam [1:0] D_SEL_V  = 2'b00;
    localparam [1:0] D_SEL_S  = 2'b01;
    localparam [1:0] D_SEL_U  = 2'b10;
    localparam [1:0] D_SEL_X  = 2'b11;

    // Task to apply reset and initialize
    task apply_reset();
        Rst     <= 1'b1;
        CE      <= 1'b0;
        ALU_Op  <= 12'h000;
        WE_PSW  <= 1'b0;
        DI      <= 8'h00;
        KI      <= 8'h00;
        @(posedge Clk);
        Rst     <= 1'b0;
        @(posedge Clk);
        CE      <= 1'b1;
    endtask

    // Task to load W register with a known value
    // Uses: A = KI, B = 0, LU_Op = OR (A | 0 = A), WE_W = 1, D_Sel = V
    task load_W(input [7:0] value);
        KI      <= value;
        DI      <= 8'h00;
        // A_Sel=0 (KI), B_Sel=1 (0), B_Inv=0, LU_Op=01 (OR), WE_W=1, D_Sel=V
        ALU_Op  <= {4'b0000, D_SEL_V, 1'b1, 1'b0, 1'b1, 1'b0, 2'b01};
        @(posedge Clk);
        // Verify W was loaded
        if (W !== value) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] load_W failed. Expected W=%h, got %h", value, W);
        end
    endtask

    // Task to perform a logical operation and check the result on DO
    // This task assumes W is already loaded with the desired B operand value.
    // It sets up the ALU to perform the logical op and route V to DO.
    task test_logical_op(
        input [1:0] lu_op,
        input       a_sel,      // 0: KI, 1: DI
        input [7:0] a_val,
        input       b_sel,      // 0: W, 1: 0
        input       b_inv,
        input [7:0] expected_result
    );
        reg [7:0] a_operand;
        reg [7:0] b_operand;
        reg [7:0] y_operand;
        reg [7:0] computed;

        // Drive the operand inputs
        if (a_sel == 1'b0) begin
            KI <= a_val;
            DI <= 8'h00;
        end else begin
            DI <= a_val;
            KI <= 8'h00;
        end

        // Construct ALU_Op
        // Bits: [11:8]=0, [7:6]=D_Sel=V, [5]=WE_W=0, [4]=B_Inv, [3]=B_Sel, [2]=A_Sel, [1:0]=LU_Op
        ALU_Op <= {4'b0000, D_SEL_V, 1'b0, b_inv, b_sel, a_sel, lu_op};
        @(posedge Clk);

        // Check DO against expected
        if (DO !== expected_result) begin
            // Compute operands for error message
            a_operand = a_val;
            if (b_sel == 1'b0)
                b_operand = W;
            else
                b_operand = 8'h00;
            y_operand = b_inv ? ~b_operand : b_operand;
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Logical op LU_Op=%b, A=%h, B=%h, B_Inv=%b, Y=%h: Expected DO=%h, got %h",
                   lu_op, a_operand, b_operand, b_inv, y_operand, expected_result, DO);
        end
    endtask

    // Task to test NOT operation (LU_Op=00)
    // NOT A: result = ~A. B operand is ignored.
    task test_not_op(input [7:0] a_val);
        reg [7:0] expected;
        expected = ~a_val;
        // A from KI, B_Sel=1 (0), B_Inv=0 (don't care for NOT)
        test_logical_op(2'b00, 1'b0, a_val, 1'b1, 1'b0, expected);
    endtask

    // Task to test OR operation (LU_Op=01)
    task test_or_op(input [7:0] a_val, input [7:0] b_val, input b_inv);
        reg [7:0] y_val;
        reg [7:0] expected;
        y_val = b_inv ? ~b_val : b_val;
        expected = a_val | y_val;
        // Load W with b_val, then test with B_Sel=0 (W)
        load_W(b_val);
        test_logical_op(2'b01, 1'b0, a_val, 1'b0, b_inv, expected);
    endtask

    // Task to test AND operation (LU_Op=10)
    task test_and_op(input [7:0] a_val, input [7:0] b_val, input b_inv);
        reg [7:0] y_val;
        reg [7:0] expected;
        y_val = b_inv ? ~b_val : b_val;
        expected = a_val & y_val;
        load_W(b_val);
        test_logical_op(2'b10, 1'b0, a_val, 1'b0, b_inv, expected);
    endtask

    // Task to test XOR operation (LU_Op=11)
    task test_xor_op(input [7:0] a_val, input [7:0] b_val, input b_inv);
        reg [7:0] y_val;
        reg [7:0] expected;
        y_val = b_inv ? ~b_val : b_val;
        expected = a_val ^ y_val;
        load_W(b_val);
        test_logical_op(2'b11, 1'b0, a_val, 1'b0, b_inv, expected);
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Apply reset
        apply_reset();

        // =============================================
        // Test NOT operation (LU_Op = 00)
        // =============================================
        $display("Testing NOT operation...");
        test_not_op(8'h00);
        test_not_op(8'hFF);
        test_not_op(8'hAA);
        test_not_op(8'h55);
        test_not_op(8'h0F);
        test_not_op(8'hF0);
        test_not_op(8'h01);
        test_not_op(8'h80);

        // =============================================
        // Test OR operation (LU_Op = 01)
        // =============================================
        $display("Testing OR operation (B_Inv=0)...");
        test_or_op(8'h00, 8'h00, 1'b0);
        test_or_op(8'hFF, 8'h00, 1'b0);
        test_or_op(8'h00, 8'hFF, 1'b0);
        test_or_op(8'hAA, 8'h55, 1'b0);
        test_or_op(8'h0F, 8'hF0, 1'b0);
        test_or_op(8'h12, 8'h34, 1'b0);
        test_or_op(8'h80, 8'h01, 1'b0);
        test_or_op(8'hFF, 8'hFF, 1'b0);

        $display("Testing OR operation (B_Inv=1)...");
        test_or_op(8'h00, 8'h00, 1'b1);  // 0 | ~0 = FF
        test_or_op(8'hAA, 8'h55, 1'b1);  // AA | ~55 = AA | AA = AA? No: ~55=AA, AA|AA=AA
        test_or_op(8'h0F, 8'hF0, 1'b1);  // 0F | ~F0 = 0F | 0F = 0F
        test_or_op(8'h12, 8'hED, 1'b1);  // 12 | ~ED = 12 | 12 = 12

        // =============================================
        // Test AND operation (LU_Op = 10)
        // =============================================
        $display("Testing AND operation (B_Inv=0)...");
        test_and_op(8'h00, 8'h00, 1'b0);
        test_and_op(8'hFF, 8'h00, 1'b0);
        test_and_op(8'h00, 8'hFF, 1'b0);
        test_and_op(8'hAA, 8'h55, 1'b0);
        test_and_op(8'h0F, 8'hF0, 1'b0);
        test_and_op(8'h12, 8'h34, 1'b0);
        test_and_op(8'h80, 8'h01, 1'b0);
        test_and_op(8'hFF, 8'hFF, 1'b0);

        $display("Testing AND operation (B_Inv=1)...");
        test_and_op(8'hFF, 8'h00, 1'b1);  // FF & ~0 = FF & FF = FF
        test_and_op(8'hAA, 8'h55, 1'b1);  // AA & ~55 = AA & AA = AA
        test_and_op(8'h0F, 8'hF0, 1'b1);  // 0F & ~F0 = 0F & 0F = 0F
        test_and_op(8'h12, 8'hED, 1'b1);  // 12 & ~ED = 12 & 12 = 12

        // =============================================
        // Test XOR operation (LU_Op = 11)
        // =============================================
        $display("Testing XOR operation (B_Inv=0)...");
        test_xor_op(8'h00, 8'h00, 1'b0);
        test_xor_op(8'hFF, 8'h00, 1'b0);
        test_xor_op(8'h00, 8'hFF, 1'b0);
        test_xor_op(8'hAA, 8'h55, 1'b0);
        test_xor_op(8'h0F, 8'hF0, 1'b0);
        test_xor_op(8'h12, 8'h34, 1'b0);
        test_xor_op(8'h80, 8'h01, 1'b0);
        test_xor_op(8'hFF, 8'hFF, 1'b0);

        $display("Testing XOR operation (B_Inv=1)...");
        test_xor_op(8'h00, 8'h00, 1'b1);  // 0 ^ ~0 = 0 ^ FF = FF
        test_xor_op(8'hAA, 8'h55, 1'b1);  // AA ^ ~55 = AA ^ AA = 00
        test_xor_op(8'h0F, 8'hF0, 1'b1);  // 0F ^ ~F0 = 0F ^ 0F = 00
        test_xor_op(8'h12, 8'hED, 1'b1);  // 12 ^ ~ED = 12 ^ 12 = 00

        // =============================================
        // Test with A selected from DI (A_Sel = 1)
        // =============================================
        $display("Testing logical operations with A from DI...");
        // NOT with A from DI
        begin
            reg [7:0] expected;
            expected = ~8'hA5;
            DI <= 8'hA5;
            KI <= 8'h00;
            // A_Sel=1 (DI), B_Sel=1 (0), B_Inv=0, LU_Op=00, WE_W=0, D_Sel=V
            ALU_Op <= {4'b0000, D_SEL_V, 1'b0, 1'b0, 1'b1, 1'b1, 2'b00};
            @(posedge Clk);
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] NOT with A from DI failed. Expected %h, got %h", expected, DO);
            end
        end

        // OR with A from DI, B from W
        begin
            reg [7:0] expected;
            load_W(8'h5A);
            expected = 8'hA5 | 8'h5A;
            DI <= 8'hA5;
            KI <= 8'h00;
            // A_Sel=1, B_Sel=0, B_Inv=0, LU_Op=01, WE_W=0, D_Sel=V
            ALU_Op <= {4'b0000, D_SEL_V, 1'b0, 1'b0, 1'b0, 1'b1, 2'b01};
            @(posedge Clk);
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] OR with A from DI failed. Expected %h, got %h", expected, DO);
            end
        end

        // AND with A from DI, B from W
        begin
            reg [7:0] expected;
            load_W(8'h5A);
            expected = 8'hA5 & 8'h5A;
            DI <= 8'hA5;
            KI <= 8'h00;
            // A_Sel=1, B_Sel=0, B_Inv=0, LU_Op=10, WE_W=0, D_Sel=V
            ALU_Op <= {4'b0000, D_SEL_V, 1'b0, 1'b0, 1'b0, 1'b1, 2'b10};
            @(posedge Clk);
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND with A from DI failed. Expected %h, got %h", expected, DO);
            end
        end

        // XOR with A from DI, B from W
        begin
            reg [7:0] expected;
            load_W(8'h5A);
            expected = 8'hA5 ^ 8'h5A;
            DI <= 8'hA5;
            KI <= 8'h00;
            // A_Sel=1, B_Sel=0, B_Inv=0, LU_Op=11, WE_W=0, D_Sel=V
            ALU_Op <= {4'b0000, D_SEL_V, 1'b0, 1'b0, 1'b0, 1'b1, 2'b11};
            @(posedge Clk);
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] XOR with A from DI failed. Expected %h, got %h", expected, DO);
            end
        end

        // =============================================
        // Test with B_Sel=1 (B=0) for all operations
        // =============================================
        $display("Testing logical operations with B=0...");
        // OR: A | 0 = A
        begin
            reg [7:0] expected;
            expected = 8'h3C;
            KI <= 8'h3C;
            ALU_Op <= {4'b0000, D_SEL_V, 1'b0, 1'b0, 1'b1, 1'b0, 2'b01};
            @(posedge Clk);
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] OR with B=0 failed. Expected %h, got %h", expected, DO);
            end
        end
        // AND: A & 0 = 0
        begin
            reg [7:0] expected;
            expected = 8'h00;
            KI <= 8'h3C;
            ALU_Op <= {4'b0000, D_SEL_V, 1'b0, 1'b0, 1'b1, 1'b0, 2'b10};
            @(posedge Clk);
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND with B=0 failed. Expected %h, got %h", expected, DO);
            end
        end
        // XOR: A ^ 0 = A
        begin
            reg [7:0] expected;
            expected = 8'h3C;
            KI <= 8'h3C;
            ALU_Op <= {4'b0000, D_SEL_V, 1'b0, 1'b0, 1'b1, 1'b0, 2'b11};
            @(posedge Clk);
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] XOR with B=0 failed. Expected %h, got %h", expected, DO);
            end
        end

        // =============================================
        // Test with B_Sel=1, B_Inv=1 (Y = ~0 = FF)
        // =============================================
        $display("Testing logical operations with B=0, B_Inv=1 (Y=FF)...");
        // OR: A | FF = FF
        begin
            reg [7:0] expected;
            expected = 8'hFF;
            KI <= 8'h3C;
            ALU_Op <= {4'b0000, D_SEL_V, 1'b0, 1'b1, 1'b1, 1'b0, 2'b01};
            @(posedge Clk);
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] OR with B=0,B_Inv=1 failed. Expected %h, got %h", expected, DO);
            end
        end
        // AND: A & FF = A
        begin
            reg [7:0] expected;
            expected = 8'h3C;
            KI <= 8'h3C;
            ALU_Op <= {4'b0000, D_SEL_V, 1'b0, 1'b1, 1'b1, 1'b0, 2'b10};
            @(posedge Clk);
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND with B=0,B_Inv=1 failed. Expected %h, got %h", expected, DO);
            end
        end
        // XOR: A ^ FF = ~A
        begin
            reg [7:0] expected;
            expected = ~8'h3C;
            KI <= 8'h3C;
            ALU_Op <= {4'b0000, D_SEL_V, 1'b0, 1'b1, 1'b1, 1'b0, 2'b11};
            @(posedge Clk);
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] XOR with B=0,B_Inv=1 failed. Expected %h, got %h", expected, DO);
            end
        end

        // =============================================
        // Corner case: Verify W is not modified when WE_W=0
        // =============================================
        $display("Testing W preservation when WE_W=0...");
        begin
            reg [7:0] saved_W;
            load_W(8'h6B);
            saved_W = W;
            // Perform a logical op with WE_W=0
            KI <= 8'h11;
            ALU_Op <= {4'b0000, D_SEL_V, 1'b0, 1'b0, 1'b0, 1'b0, 2'b01}; // A|B, WE_W=0
            @(posedge Clk);
            if (W !== saved_W) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] W modified when WE_W=0. Expected %h, got %h", saved_W, W);
            end
        end

        // All tests passed
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        $finish;
    end

endmodule
