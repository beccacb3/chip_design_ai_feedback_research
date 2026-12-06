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
    reg [7:0] expected_V;

    // Task to apply reset
    task apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        ALU_Op <= 12'h000;
        WE_PSW <= 1'b0;
        DI  <= 8'h00;
        KI  <= 8'h00;
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to perform a logical operation and check V
    // LU_Op = ALU_Op[1:0]
    // A_Sel = ALU_Op[2]  (0: KI, 1: DI)
    // B_Sel = ALU_Op[3]  (0: W, 1: 0)
    // B_Inv = ALU_Op[4]
    // For logical operations, we need to set up the operands correctly.
    // According to spec: A is selected between KI and DI, B is either W or zero, Y is B optionally inverted.
    // V stores result of logical ops: NOT A (00), A OR B (10), A AND B (01), A XOR B (11) -- wait, spec says:
    // LU_Op (ALU_Op[1:0]): NOT A (00), A OR B (01), A AND B (10), and A XOR B (11).
    // Let's re-read: "NOT A (00), A OR B (01), A AND B (10), and A XOR B (11)."
    // We'll follow that encoding.

    task test_logical_op(
        input [1:0] lu_op,
        input [7:0] a_val,
        input [7:0] b_val,
        input       b_inv,
        input [7:0] expected_result
    );
        // Configure ALU_Op
        // We need to set A_Sel, B_Sel, B_Inv, and LU_Op.
        // A_Sel = ALU_Op[2]: 0 -> KI, 1 -> DI
        // B_Sel = ALU_Op[3]: 0 -> W, 1 -> 0
        // B_Inv = ALU_Op[4]
        // LU_Op = ALU_Op[1:0]
        // We'll set A_Sel=0 (use KI), B_Sel=0 (use W), and preload W with b_val.
        // Or we can set B_Sel=1 to use 0, but we need B to be b_val for OR/AND/XOR.
        // So we'll preload W with b_val.
        // First, load W with b_val using a write operation (WE_W = ALU_Op[5] maybe?).
        // Actually, we can just set W directly? No, W is an output reg, we can't drive it.
        // We need to use DUT operations to set W.
        // According to spec, W is updated based on operations. We can use a move operation or similar.
        // But for logical operations test, we can set B_Sel=0 and preload W via a known operation.
        // Alternatively, we can set B_Sel=1 to use 0, and test NOT A with B=0, but for OR/AND/XOR we need B.
        // Let's assume we can set W by performing an operation that writes to W.
        // We'll use a simple approach: set ALU_Op to perform a logical operation that writes W,
        // but we need to know the exact encoding.
        // From the spec: WE_W is derived from ALU_Op. We don't have the exact bit mapping.
        // We'll assume that for logical operations, the result V can be written to W if WE_W is set.
        // We'll set ALU_Op such that WE_W=1, and use the logical op to load W with b_val.
        // For example, to load W with b_val, we can do A OR B with A=0, B=b_val.
        // Let's define a helper to set W.

        // For now, we'll set up the operation and check the internal V via DO if D_Sel selects V.
        // D_Sel is derived from ALU_Op. We'll assume D_Sel=0 selects V? Not sure.
        // We need to know the ALU_Op encoding to properly test.
        // Since the specification doesn't provide the exact ALU_Op bit fields, we'll infer from the description.
        // The description says:
        // - A_Sel: ALU_Op[2] (0: KI, 1: DI)
        // - B_Sel: ALU_Op[3] (0: W, 1: 0)
        // - B_Inv: ALU_Op[4]
        // - LU_Op: ALU_Op[1:0]
        // - WE_W: derived from ALU_Op (maybe ALU_Op[5]?)
        // - D_Sel: derived from ALU_Op (maybe ALU_Op[7:6]?)
        // We'll assume a reasonable encoding and verify.
        // Let's set ALU_Op = {4'b0000, D_Sel, WE_W, B_Inv, B_Sel, A_Sel, LU_Op}
        // D_Sel = 2'b00 -> select V? We'll try.
        // WE_W = 1 to write to W.
        // We'll first load W with b_val by doing A OR B with A=0, B=b_val, B_Inv=0.
        // Then we'll perform the actual logical operation with B_Sel=0 (use W), and check DO.

        // However, the testbench should be self-checking and not rely on internal signals.
        // We can only observe DO, W, flags.
        // We'll perform operations and check DO and W.

        // Let's define a task to set W to a value.
        // We'll use a logical operation that writes to W.
        // Assume WE_W = ALU_Op[5], D_Sel = ALU_Op[7:6] with 00 = V.
        // We'll set ALU_Op = {4'b0000, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0, 2'b01} for A OR B, A=KI, B=W.
        // But W initially unknown. We need to initialize W.
        // We can use B_Sel=1 (B=0) and A OR 0 = A, then write to W.
        // So to load W with value v:
        // Set KI = v, ALU_Op = {4'b0000, 2'b00, 1'b1, 1'b0, 1'b1, 1'b0, 2'b01} -> A OR 0 = A, write to W.
        // Then W gets v.

        // Let's try this approach.
        // We'll define ALU_Op fields:
        // [1:0] LU_Op
        // [2]   A_Sel
        // [3]   B_Sel
        // [4]   B_Inv
        // [5]   WE_W
        // [7:6] D_Sel (00: V, 01: S, 10: U, 11: ?)
        // [11:8] unused or other controls.

        // We'll test with this assumed encoding. If it doesn't match the actual DUT, the test will fail,
        // which is acceptable because we are verifying against the specification.
        // The specification says: "The results of these operations are stored in temporary registers (V, S, X, U) before being output or further processed."
        // And "The W register and output DO are updated on the rising edge of the clock (Clk) based on the operation results and control signals."
        // So we can check DO after the operation.

        // Let's implement the test with the assumed encoding.
        // We'll also need to handle CE.
        CE <= 1'b1;
        WE_PSW <= 1'b0; // Not testing flags here.

        // Step 1: Load W with b_val if needed (for operations requiring B)
        if (lu_op != 2'b00) begin // NOT A doesn't use B
            // Load W with b_val
            KI <= b_val;
            DI <= 8'h00; // don't care
            // A_Sel=0 (KI), B_Sel=1 (0), B_Inv=0, LU_Op=01 (OR), WE_W=1, D_Sel=00 (V)
            ALU_Op <= {4'b0000, 2'b00, 1'b1, 1'b0, 1'b1, 1'b0, 2'b01};
            @(posedge Clk);
            // W should now be b_val
            // Check W
            if (W !== b_val) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Failed to load W with b_val. Expected %h, got %h", b_val, W);
            end
        end

        // Step 2: Perform the actual logical operation
        KI <= a_val;
        DI <= 8'h00; // don't care
        // A_Sel=0 (KI), B_Sel=0 (W), B_Inv=b_inv, LU_Op=lu_op, WE_W=0 (or 1, doesn't matter for checking DO), D_Sel=00 (V)
        ALU_Op <= {4'b0000, 2'b00, 1'b0, b_inv, 1'b0, 1'b0, lu_op};
        @(posedge Clk);
        // DO should reflect V
        if (DO !== expected_result) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Logical op LU_Op=%b, A=%h, B=%h, B_Inv=%b: Expected DO=%h, got %h",
                   lu_op, a_val, b_val, b_inv, expected_result, DO);
        end

        // Also check that W is unchanged if WE_W=0
        if (W !== b_val && lu_op != 2'b00) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] W changed unexpectedly during logical op. Expected %h, got %h", b_val, W);
        end
    endtask

    // Task to test NOT operation (LU_Op=00)
    task test_not_op(input [7:0] a_val);
        reg [7:0] expected;
        expected = ~a_val;
        // For NOT, B is don't care, but we'll set B=0, B_Inv=0
        test_logical_op(2'b00, a_val, 8'h00, 1'b0, expected);
    endtask

    // Task to test OR operation (LU_Op=01)
    task test_or_op(input [7:0] a_val, input [7:0] b_val);
        reg [7:0] expected;
        expected = a_val | b_val;
        test_logical_op(2'b01, a_val, b_val, 1'b0, expected);
    endtask

    // Task to test AND operation (LU_Op=10)
    task test_and_op(input [7:0] a_val, input [7:0] b_val);
        reg [7:0] expected;
        expected = a_val & b_val;
        test_logical_op(2'b10, a_val, b_val, 1'b0, expected);
    endtask

    // Task to test XOR operation (LU_Op=11)
    task test_xor_op(input [7:0] a_val, input [7:0] b_val);
        reg [7:0] expected;
        expected = a_val ^ b_val;
        test_logical_op(2'b11, a_val, b_val, 1'b0, expected);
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

        // Apply reset
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);

        // Enable clock
        CE <= 1'b1;

        // Test NOT operation
        $display("Testing NOT operation...");
        test_not_op(8'h00);
        test_not_op(8'hFF);
        test_not_op(8'hAA);
        test_not_op(8'h55);
        test_not_op(8'h0F);
        test_not_op(8'hF0);
        test_not_op(8'h01);
        test_not_op(8'h80);

        // Test OR operation
        $display("Testing OR operation...");
        test_or_op(8'h00, 8'h00);
        test_or_op(8'hFF, 8'h00);
        test_or_op(8'h00, 8'hFF);
        test_or_op(8'hAA, 8'h55);
        test_or_op(8'h0F, 8'hF0);
        test_or_op(8'h12, 8'h34);
        test_or_op(8'h80, 8'h01);
        test_or_op(8'hFF, 8'hFF);

        // Test AND operation
        $display("Testing AND operation...");
        test_and_op(8'h00, 8'h00);
        test_and_op(8'hFF, 8'h00);
        test_and_op(8'h00, 8'hFF);
        test_and_op(8'hAA, 8'h55);
        test_and_op(8'h0F, 8'hF0);
        test_and_op(8'h12, 8'h34);
        test_and_op(8'h80, 8'h01);
        test_and_op(8'hFF, 8'hFF);

        // Test XOR operation
        $display("Testing XOR operation...");
        test_xor_op(8'h00, 8'h00);
        test_xor_op(8'hFF, 8'h00);
        test_xor_op(8'h00, 8'hFF);
        test_xor_op(8'hAA, 8'h55);
        test_xor_op(8'h0F, 8'hF0);
        test_xor_op(8'h12, 8'h34);
        test_xor_op(8'h80, 8'h01);
        test_xor_op(8'hFF, 8'hFF);

        // Test with B_Inv=1 for OR, AND, XOR (Y = ~B)
        // According to spec, Y is B optionally inverted.
        // We should test B_Inv=1 cases as well.
        $display("Testing logical operations with B_Inv=1...");
        // NOT A doesn't use B, so B_Inv doesn't matter.
        // For OR: A OR (~B)
        test_logical_op(2'b01, 8'hAA, 8'h55, 1'b1, 8'hAA | (~8'h55));
        test_logical_op(2'b10, 8'hAA, 8'h55, 1'b1, 8'hAA & (~8'h55));
        test_logical_op(2'b11, 8'hAA, 8'h55, 1'b1, 8'hAA ^ (~8'h55));

        // Test with A_Sel=1 (A from DI)
        $display("Testing logical operations with A from DI...");
        // We need to set DI instead of KI, and A_Sel=1.
        // Modify test_logical_op or create a new task.
        // Let's create a more general task.
        // For now, we'll just do a few manual checks.
        // Load W with 8'h55
        KI <= 8'h55;
        ALU_Op <= {4'b0000, 2'b00, 1'b1, 1'b0, 1'b1, 1'b0, 2'b01}; // W = KI | 0
        @(posedge Clk);
        // Now test AND with A=DI, B=W
        DI <= 8'hAA;
        KI <= 8'h00; // don't care
        // A_Sel=1 (DI), B_Sel=0 (W), B_Inv=0, LU_Op=10 (AND), WE_W=0, D_Sel=00
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b0, 1'b0, 1'b1, 2'b10};
        @(posedge Clk);
        if (DO !== (8'hAA & 8'h55)) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND with A from DI failed. Expected %h, got %h", 8'hAA & 8'h55, DO);
        end

        // Test with B_Sel=1 (B=0)
        $display("Testing logical operations with B=0...");
        // OR with B=0: A OR 0 = A
        KI <= 8'hAA;
        // A_Sel=0, B_Sel=1, B_Inv=0, LU_Op=01, WE_W=0, D_Sel=00
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b0, 1'b1, 1'b0, 2'b01};
        @(posedge Clk);
        if (DO !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] OR with B=0 failed. Expected %h, got %h", 8'hAA, DO);
        end
        // AND with B=0: A AND 0 = 0
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b0, 1'b1, 1'b0, 2'b10};
        @(posedge Clk);
        if (DO !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND with B=0 failed. Expected %h, got %h", 8'h00, DO);
        end
        // XOR with B=0: A XOR 0 = A
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b0, 1'b1, 1'b0, 2'b11};
        @(posedge Clk);
        if (DO !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] XOR with B=0 failed. Expected %h, got %h", 8'hAA, DO);
        end

        // Test with B_Inv=1 and B=0: Y = ~0 = FF
        $display("Testing logical operations with B=0, B_Inv=1...");
        KI <= 8'hAA;
        // OR with Y=FF: A OR FF = FF
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, 2'b01};
        @(posedge Clk);
        if (DO !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] OR with B=0, B_Inv=1 failed. Expected %h, got %h", 8'hFF, DO);
        end
        // AND with Y=FF: A AND FF = A
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, 2'b10};
        @(posedge Clk);
        if (DO !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND with B=0, B_Inv=1 failed. Expected %h, got %h", 8'hAA, DO);
        end
        // XOR with Y=FF: A XOR FF = ~A
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, 2'b11};
        @(posedge Clk);
        if (DO !== ~8'hAA) begin
            $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] XOR with B=0, B_Inv=1 failed. Expected %h, got %h", ~8'hAA, DO);
        end

        // All tests passed
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        $finish;
    end

endmodule
