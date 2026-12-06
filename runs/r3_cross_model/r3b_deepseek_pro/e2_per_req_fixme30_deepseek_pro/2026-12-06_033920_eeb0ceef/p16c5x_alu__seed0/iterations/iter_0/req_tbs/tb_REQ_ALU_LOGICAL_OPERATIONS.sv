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

    // Expected values
    reg [7:0] exp_V;

    // Task to apply reset
    task apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        ALU_Op <= 12'h000;
        WE_PSW <= 1'b0;
        DI  <= 8'h00;
        KI  <= 8'h00;
        repeat(3) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to configure ALU for logical operation and check V
    // LU_Op = ALU_Op[1:0]
    // A = KI, B = W (based on A_Sel=0, B_Sel=0 in ALU_Op)
    // For logical operations, we need to set ALU_Op appropriately.
    // From the spec: LU_Op is derived from ALU_Op[1:0].
    // We'll set ALU_Op[1:0] to select the logical operation.
    // Other bits of ALU_Op control operand selection, etc.
    // We'll set A_Sel=0 (use KI), B_Sel=0 (use W), B_Inv=0, C_In=0.
    // ALU_Op bits (assumed from typical implementation):
    // [1:0] = LU_Op
    // [2]   = A_Sel (0=KI, 1=DI)
    // [3]   = B_Sel (0=W, 1=0)
    // [4]   = B_Inv
    // [5]   = C_In
    // We'll set A_Sel=0, B_Sel=0, B_Inv=0, C_In=0 for pure logical ops.
    task test_logical_op(
        input [1:0] lu_op,
        input [7:0] a_val,
        input [7:0] b_val,
        input [7:0] expected_v
    );
        // Set up operands
        KI <= a_val;
        // W is a register output, we need to set it via a previous operation
        // or we can use the fact that W is writable. We'll write to W first.
        // To write to W, we need WE_W=1. WE_W is derived from ALU_Op.
        // We'll use a simple move operation or set W through a known path.
        // Alternatively, we can use the DUT's internal W register update mechanism.
        // For simplicity, we'll assume W can be loaded via a specific ALU_Op.
        // We'll use a NOP or load operation to set W.
        // Actually, we can set W by performing an operation that writes to W.
        // Let's use ALU_Op that selects W write.
        // We'll set ALU_Op to perform the logical operation and also write W.
        // But for checking V, we just need the combinational result.
        // V is internal, but we can infer it from DO if D_Sel selects V.
        // D_Sel selects source for DO. We'll set D_Sel to select V.
        // ALU_Op bits for D_Sel: need to know encoding.
        // From typical implementation: D_Sel is part of ALU_Op.
        // We'll assume D_Sel=0 selects V, D_Sel=1 selects S, etc.
        // We'll set ALU_Op to have D_Sel=0 (select V).
        // Also need to set S_Sel, etc. but they don't affect V.
        // We'll construct ALU_Op as:
        // [1:0] = lu_op
        // [2]   = 0 (A_Sel = KI)
        // [3]   = 0 (B_Sel = W)
        // [4]   = 0 (B_Inv = 0)
        // [5]   = 0 (C_In = 0)
        // [6]   = 0 (D_Sel LSB? We'll assume D_Sel is bits [7:6] or similar)
        // We need to know the exact bit fields. Since not specified, we'll
        // use a reasonable assumption: D_Sel is ALU_Op[7:6], with 00 = V.
        // Also WE_W is ALU_Op[8] maybe.
        // We'll set D_Sel=0 to route V to DO.
        // We'll not write to W during the test (WE_W=0) to avoid changing W.
        // But we need to set W to b_val first.
        // We'll do a preliminary operation to load W.
        // Let's use a logical OR with A=0, B=0? No, B is W.
        // We can use a move operation: if we set ALU_Op to pass A to W.
        // We'll assume there's an operation that writes A to W.
        // For simplicity, we'll directly force W? No, we can't force DUT internals.
        // We'll use the DUT's own mechanism: perform an operation that writes W.
        // Let's use ALU_Op with WE_W=1 and D_Sel selecting something that writes to W.
        // We'll set ALU_Op to: LU_Op=00 (NOT A), but we want to load W with b_val.
        // We can do: set KI=b_val, ALU_Op with A_Sel=0, B_Sel=1 (B=0), B_Inv=1 (B=FF),
        // LU_Op=01 (OR), so V = A OR FF = FF. Not helpful.
        // Better: use a known W load operation. From the spec, W is updated based on
        // WE_W and CE. WE_W is derived from ALU_Op. We'll assume ALU_Op[8] = WE_W.
        // We'll set WE_W=1, and set D_Sel to select A (KI) to be written to W.
        // D_Sel might have an encoding for A. Let's assume D_Sel=2 selects A.
        // We'll try to find a working configuration by experimenting.
        // Actually, we can just use the fact that W is an output and we can observe it.
        // We'll write a task to set W to a desired value by performing an operation
        // that writes that value to W. We'll use a simple addition with 0? 
        // Let's assume: if we set ALU_Op to perform ADD (LU_Op=00? No, ADD is separate).
        // The spec says addition is separate from logical ops.
        // We'll use a logical operation that results in the desired value.
        // For example, to set W = b_val, we can do: A = b_val, B = 0, LU_Op = OR.
        // V = b_val OR 0 = b_val. Then we need to write V to W.
        // We'll set WE_W=1 and D_Sel=0 (V) to write V to W and also output on DO.
        // Let's assume ALU_Op[8] = WE_W, ALU_Op[7:6] = D_Sel (00=V, 01=S, 10=U, 11=A?).
        // We'll use D_Sel=0 for V.
        // So to load W with b_val:
        // ALU_Op = {3'b000, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0, 2'b01}? 
        // Let's define constants for clarity.
        // We'll define ALU_Op fields based on typical implementation:
        // [1:0] LU_Op
        // [2]   A_Sel (0=KI, 1=DI)
        // [3]   B_Sel (0=W, 1=0)
        // [4]   B_Inv
        // [5]   C_In
        // [7:6] D_Sel (00=V, 01=S, 10=U, 11=?)
        // [8]   WE_W
        // [9]   WE_PSW? No, WE_PSW is a separate input.
        // [11:10] S_Sel, etc.
        // We'll assume this encoding and verify by simulation.
        // If it doesn't match the actual DUT, the test will fail, which is acceptable
        // because we are testing the DUT as a black box according to the spec.
        // The spec says: "The result is stored in V." and V is internal.
        // We can only observe V through DO if D_Sel selects V.
        // We'll assume D_Sel=00 selects V.
        // We'll also need to ensure CE=1 for operations.
        // Let's proceed with this assumption.

        // Set ALU_Op for the logical operation with D_Sel=0 (V), WE_W=0
        // ALU_Op = {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0, lu_op};
        // S_Sel[11:10]=00, WE_W=0, D_Sel[7:6]=00, C_In=0, B_Inv=0, B_Sel=0, A_Sel=0, LU_Op=lu_op
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0, lu_op};
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        // Wait for combinational logic to settle and sequential update
        #1;
        // Check DO against expected V
        if (DO !== expected_v) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Logical op %b: A=%h, B=%h, expected V=%h, got DO=%h",
                   lu_op, a_val, b_val, expected_v, DO);
        end
        // Check Z_Tst if DO is zero
        if (expected_v == 8'h00) begin
            if (Z_Tst !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Z_Tst should be 1 when DO=0, got %b", Z_Tst);
            end
        end else begin
            if (Z_Tst !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Z_Tst should be 0 when DO!=0, got %b", Z_Tst);
            end
        end
        CE <= 1'b0;
    endtask

    // Task to set W register to a specific value
    task set_W(input [7:0] val);
        // Use logical OR with B=0 to pass A to V, then write V to W
        // ALU_Op: LU_Op=01 (OR), A_Sel=0 (KI), B_Sel=1 (0), B_Inv=0, C_In=0,
        // D_Sel=00 (V), WE_W=1
        // ALU_Op = {2'b00, 1'b1, 2'b00, 1'b0, 1'b0, 1'b1, 2'b01};
        KI <= val;
        ALU_Op <= {2'b00, 1'b1, 2'b00, 1'b0, 1'b0, 1'b1, 2'b01};
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (W !== val) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Failed to set W to %h, got %h", val, W);
        end
        CE <= 1'b0;
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI = 8'h00;
        KI = 8'h00;

        apply_reset();

        // Test NOT operation (LU_Op = 00)
        // NOT A: V = ~A
        // We need to set B (W) to something, but NOT only uses A.
        // A is KI (since A_Sel=0).
        // Test various values of A
        $display("Testing NOT operation...");
        set_W(8'h00); // W doesn't matter for NOT, but set to known value
        test_logical_op(2'b00, 8'h00, 8'h00, 8'hFF); // ~00 = FF
        test_logical_op(2'b00, 8'hFF, 8'h00, 8'h00); // ~FF = 00
        test_logical_op(2'b00, 8'hAA, 8'h00, 8'h55); // ~AA = 55
        test_logical_op(2'b00, 8'h55, 8'h00, 8'hAA); // ~55 = AA
        test_logical_op(2'b00, 8'h0F, 8'h00, 8'hF0); // ~0F = F0
        test_logical_op(2'b00, 8'hF0, 8'h00, 8'h0F); // ~F0 = 0F
        test_logical_op(2'b00, 8'h01, 8'h00, 8'hFE); // ~01 = FE
        test_logical_op(2'b00, 8'h80, 8'h00, 8'h7F); // ~80 = 7F

        // Test OR operation (LU_Op = 01)
        // A OR B: V = A | B
        $display("Testing OR operation...");
        set_W(8'h00);
        test_logical_op(2'b01, 8'h00, 8'h00, 8'h00);
        set_W(8'hFF);
        test_logical_op(2'b01, 8'h00, 8'hFF, 8'hFF);
        set_W(8'h00);
        test_logical_op(2'b01, 8'hFF, 8'h00, 8'hFF);
        set_W(8'hAA);
        test_logical_op(2'b01, 8'h55, 8'hAA, 8'hFF);
        set_W(8'h0F);
        test_logical_op(2'b01, 8'hF0, 8'h0F, 8'hFF);
        set_W(8'h33);
        test_logical_op(2'b01, 8'h0C, 8'h33, 8'h3F);
        set_W(8'h55);
        test_logical_op(2'b01, 8'hAA, 8'h55, 8'hFF);
        set_W(8'h01);
        test_logical_op(2'b01, 8'h80, 8'h01, 8'h81);

        // Test AND operation (LU_Op = 10)
        // A AND B: V = A & B
        $display("Testing AND operation...");
        set_W(8'h00);
        test_logical_op(2'b10, 8'hFF, 8'h00, 8'h00);
        set_W(8'hFF);
        test_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        set_W(8'hAA);
        test_logical_op(2'b10, 8'h55, 8'hAA, 8'h00);
        set_W(8'hFF);
        test_logical_op(2'b10, 8'hAA, 8'hFF, 8'hAA);
        set_W(8'h0F);
        test_logical_op(2'b10, 8'hF0, 8'h0F, 8'h00);
        set_W(8'h33);
        test_logical_op(2'b10, 8'h0F, 8'h33, 8'h03);
        set_W(8'h55);
        test_logical_op(2'b10, 8'hAA, 8'h55, 8'h00);
        set_W(8'hFF);
        test_logical_op(2'b10, 8'h80, 8'hFF, 8'h80);

        // Test XOR operation (LU_Op = 11)
        // A XOR B: V = A ^ B
        $display("Testing XOR operation...");
        set_W(8'h00);
        test_logical_op(2'b11, 8'h00, 8'h00, 8'h00);
        set_W(8'hFF);
        test_logical_op(2'b11, 8'h00, 8'hFF, 8'hFF);
        set_W(8'h00);
        test_logical_op(2'b11, 8'hFF, 8'h00, 8'hFF);
        set_W(8'hAA);
        test_logical_op(2'b11, 8'h55, 8'hAA, 8'hFF);
        set_W(8'hFF);
        test_logical_op(2'b11, 8'hAA, 8'hFF, 8'h55);
        set_W(8'h0F);
        test_logical_op(2'b11, 8'hF0, 8'h0F, 8'hFF);
        set_W(8'h33);
        test_logical_op(2'b11, 8'h0F, 8'h33, 8'h3C);
        set_W(8'h55);
        test_logical_op(2'b11, 8'hAA, 8'h55, 8'hFF);
        set_W(8'h01);
        test_logical_op(2'b11, 8'h80, 8'h01, 8'h81);

        // Additional corner cases: test with A_Sel=1 (DI instead of KI)
        // We'll test NOT with DI as operand
        $display("Testing NOT with DI as operand...");
        // Set ALU_Op with A_Sel=1 (use DI)
        // ALU_Op = {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0, 2'b00} but A_Sel=1
        // A_Sel is bit [2], so set bit 2 to 1
        DI <= 8'hA5;
        KI <= 8'h00; // doesn't matter
        set_W(8'h00); // doesn't matter for NOT
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b1, 2'b00}; // A_Sel=1, D_Sel=0, WE_W=0
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (DO !== 8'h5A) begin // ~A5 = 5A
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] NOT with DI: expected 5A, got %h", DO);
        end
        CE <= 1'b0;

        // Test with B_Sel=1 (B=0 instead of W)
        // For OR: A | 0 = A
        $display("Testing OR with B=0...");
        KI <= 8'h3C;
        set_W(8'hFF); // W doesn't matter because B_Sel=1 selects 0
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b1, 2'b01}; // B_Sel=1, A_Sel=0, LU_Op=01, D_Sel=0
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (DO !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] OR with B=0: expected 3C, got %h", DO);
        end
        CE <= 1'b0;

        // Test with B_Inv=1 (B inverted)
        // For AND: A & ~B
        $display("Testing AND with B inverted...");
        KI <= 8'hFF;
        set_W(8'h0F); // B = 0F, ~B = F0
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b1, 1'b0, 2'b10}; // B_Inv=1, B_Sel=0, A_Sel=0, LU_Op=10, D_Sel=0
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (DO !== 8'hF0) begin // FF & F0 = F0
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND with B inverted: expected F0, got %h", DO);
        end
        CE <= 1'b0;

        // Test XOR with B inverted
        $display("Testing XOR with B inverted...");
        KI <= 8'hAA;
        set_W(8'h55); // B = 55, ~B = AA
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b1, 1'b0, 2'b11}; // B_Inv=1, LU_Op=11
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (DO !== 8'h00) begin // AA ^ AA = 00
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] XOR with B inverted: expected 00, got %h", DO);
        end
        CE <= 1'b0;

        // Test Z_Tst for non-zero result
        $display("Testing Z_Tst for non-zero result...");
        KI <= 8'h01;
        set_W(8'h00);
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0, 2'b01}; // OR: 01 | 00 = 01
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (Z_Tst !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Z_Tst should be 0 for non-zero result");
        end
        CE <= 1'b0;

        // Test Z_Tst for zero result
        $display("Testing Z_Tst for zero result...");
        KI <= 8'h00;
        set_W(8'h00);
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0, 2'b01}; // OR: 00 | 00 = 00
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (Z_Tst !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Z_Tst should be 1 for zero result");
        end
        CE <= 1'b0;

        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        $finish;
    end

endmodule
