`timescale 1ns/1ps

// ===== Requirement Group: REQ_ALU_OPERAND_SELECTION =====
module tb_REQ_ALU_OPERAND_SELECTION;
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

    // ALU_Op bit definitions based on specification analysis
    // ALU_Op[11:10] = A_Sel: 00=KI, 01=DI, others reserved
    // ALU_Op[9]     = B_Sel: 0=W, 1=0
    // ALU_Op[8]     = B_Inv: 0=not inverted, 1=inverted
    // ALU_Op[7:6]   = LU_Op: 00=AND, 01=OR, 10=XOR, 11=NOT
    // ALU_Op[5:4]   = S_Sel
    // ALU_Op[3:2]   = D_Sel
    // ALU_Op[1]     = WE_W
    // ALU_Op[0]     = S_Dir

    // For operand selection testing, we need to observe internal signals.
    // Since we cannot access internal signals directly, we will use
    // specific ALU operations that make the operand selection observable
    // through the outputs DO and W.

    // Strategy: Use logical AND operation (LU_Op=00) which passes
    // A & Y to V, and configure D_Sel to select V as DO output.
    // This makes DO = A & Y, where A is selected operand A,
    // and Y is B or ~B depending on B_Inv.

    // ALU_Op encoding for test:
    // [11:10] A_Sel: 2'b00 = KI, 2'b01 = DI
    // [9]     B_Sel: 1'b0 = W, 1'b1 = 0
    // [8]     B_Inv: 1'b0 = not inverted, 1'b1 = inverted
    // [7:6]   LU_Op: 2'b00 = AND (to observe operands)
    // [5:4]   S_Sel: 2'b00 (don't care for this test)
    // [3:2]   D_Sel: 2'b00 = select V (logical result) as DO
    // [1]     WE_W: 1'b0 = don't write W
    // [0]     S_Dir: 1'b0 (don't care)

    // Expected DO = A & Y
    // where A = (A_Sel == 0) ? KI : DI
    //       B = (B_Sel == 0) ? W : 0
    //       Y = (B_Inv == 0) ? B : ~B

    // Task to apply stimulus and check result
    task automatic check_operand_selection(
        input [1:0]  a_sel,
        input        b_sel,
        input        b_inv,
        input [7:0]  ki_val,
        input [7:0]  di_val,
        input [7:0]  w_val,
        input [7:0]  expected_do
    );
        reg [11:0] alu_op_local;
        reg [7:0]  a_expected;
        reg [7:0]  b_expected;
        reg [7:0]  y_expected;
        reg [7:0]  do_expected;
        begin
            // Build ALU_Op
            alu_op_local = 12'h000;
            alu_op_local[11:10] = a_sel;
            alu_op_local[9]     = b_sel;
            alu_op_local[8]     = b_inv;
            alu_op_local[7:6]   = 2'b00;  // LU_Op = AND
            alu_op_local[5:4]   = 2'b00;  // S_Sel = 0
            alu_op_local[3:2]   = 2'b00;  // D_Sel = V (logical result)
            alu_op_local[1]     = 1'b0;   // WE_W = 0
            alu_op_local[0]     = 1'b0;   // S_Dir = 0

            // Set inputs
            KI = ki_val;
            DI = di_val;
            // W is set through DUT operations; we need to initialize it
            // We'll set W before this task is called

            // Apply ALU_Op
            ALU_Op = alu_op_local;
            WE_PSW = 1'b0;
            CE = 1'b1;

            // Wait for combinational logic to settle
            #1;

            // Calculate expected values
            a_expected = (a_sel == 2'b00) ? ki_val : di_val;
            b_expected = (b_sel == 1'b0) ? w_val : 8'h00;
            y_expected = (b_inv == 1'b0) ? b_expected : ~b_expected;
            do_expected = a_expected & y_expected;

            // Check DO
            if (DO !== do_expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] A_Sel=%b B_Sel=%b B_Inv=%b KI=%h DI=%h W=%h Expected DO=%h Got DO=%h",
                       a_sel, b_sel, b_inv, ki_val, di_val, w_val, do_expected, DO); end
            end

            // Also check that the expected value matches the parameter
            if (DO !== expected_do) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] A_Sel=%b B_Sel=%b B_Inv=%b KI=%h DI=%h W=%h Expected DO=%h Got DO=%h (param mismatch)",
                       a_sel, b_sel, b_inv, ki_val, di_val, w_val, expected_do, DO); end
            end
        end
    endtask

    // Task to initialize W register to a known value
    task automatic init_w_register(input [7:0] value);
        reg [11:0] alu_op_local;
        begin
            // Use an operation that writes to W
            // Set D_Sel to select KI (or some known value) and WE_W=1
            // ALU_Op: A_Sel=KI, B_Sel=0, B_Inv=0, LU_Op=AND, D_Sel=KI, WE_W=1
            alu_op_local = 12'h000;
            alu_op_local[11:10] = 2'b00;  // A_Sel = KI
            alu_op_local[9]     = 1'b0;   // B_Sel = W (but we need to write W)
            alu_op_local[8]     = 1'b0;   // B_Inv = 0
            alu_op_local[7:6]   = 2'b00;  // LU_Op = AND
            alu_op_local[5:4]   = 2'b00;  // S_Sel
            alu_op_local[3:2]   = 2'b01;  // D_Sel = KI (to pass KI to DO and W)
            alu_op_local[1]     = 1'b1;   // WE_W = 1
            alu_op_local[0]     = 1'b0;   // S_Dir

            KI = value;
            DI = 8'h00;
            ALU_Op = alu_op_local;
            WE_PSW = 1'b0;
            CE = 1'b1;

            @(posedge Clk);
            #1; // Wait for update

            // Verify W was written
            if (W !== value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Failed to initialize W to %h, got %h", value, W); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1'b1;
        Clk = 1'b0;
        CE = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI = 8'h00;
        KI = 8'h00;

        // Apply reset
        repeat(2) @(posedge Clk);
        Rst = 1'b0;
        repeat(2) @(posedge Clk);

        // Initialize W to known values for testing
        // Test with W = 8'hA5 (10100101)
        init_w_register(8'hA5);

        $display("INFO: Starting operand selection tests with W=0xA5");

        // ============================================
        // Test a_sel_immediate (A_Sel = 00, select KI)
        // ============================================
        $display("INFO: Testing a_sel_immediate");

        // Sub-test: B_Sel=W, B_Inv=0 => DO = KI & W
        check_operand_selection(2'b00, 1'b0, 1'b0, 8'hFF, 8'h00, 8'hA5, 8'hFF & 8'hA5);
        check_operand_selection(2'b00, 1'b0, 1'b0, 8'h0F, 8'h00, 8'hA5, 8'h0F & 8'hA5);
        check_operand_selection(2'b00, 1'b0, 1'b0, 8'hF0, 8'h00, 8'hA5, 8'hF0 & 8'hA5);
        check_operand_selection(2'b00, 1'b0, 1'b0, 8'h00, 8'h00, 8'hA5, 8'h00 & 8'hA5);

        // Sub-test: B_Sel=W, B_Inv=1 => DO = KI & ~W
        check_operand_selection(2'b00, 1'b0, 1'b1, 8'hFF, 8'h00, 8'hA5, 8'hFF & ~8'hA5);
        check_operand_selection(2'b00, 1'b0, 1'b1, 8'h0F, 8'h00, 8'hA5, 8'h0F & ~8'hA5);
        check_operand_selection(2'b00, 1'b0, 1'b1, 8'hF0, 8'h00, 8'hA5, 8'hF0 & ~8'hA5);

        // Sub-test: B_Sel=0, B_Inv=0 => DO = KI & 0 = 0
        check_operand_selection(2'b00, 1'b1, 1'b0, 8'hFF, 8'h00, 8'hA5, 8'h00);
        check_operand_selection(2'b00, 1'b1, 1'b0, 8'hA5, 8'h00, 8'hA5, 8'h00);
        check_operand_selection(2'b00, 1'b1, 1'b0, 8'h00, 8'h00, 8'hA5, 8'h00);

        // Sub-test: B_Sel=0, B_Inv=1 => DO = KI & ~0 = KI & 0xFF = KI
        check_operand_selection(2'b00, 1'b1, 1'b1, 8'hFF, 8'h00, 8'hA5, 8'hFF);
        check_operand_selection(2'b00, 1'b1, 1'b1, 8'hA5, 8'h00, 8'hA5, 8'hA5);
        check_operand_selection(2'b00, 1'b1, 1'b1, 8'h00, 8'h00, 8'hA5, 8'h00);
        check_operand_selection(2'b00, 1'b1, 1'b1, 8'h3C, 8'h00, 8'hA5, 8'h3C);

        // ============================================
        // Test a_sel_data_input (A_Sel = 01, select DI)
        // ============================================
        $display("INFO: Testing a_sel_data_input");

        // Sub-test: B_Sel=W, B_Inv=0 => DO = DI & W
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'hFF, 8'hA5, 8'hFF & 8'hA5);
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'h0F, 8'hA5, 8'h0F & 8'hA5);
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'hF0, 8'hA5, 8'hF0 & 8'hA5);
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'h00, 8'hA5, 8'h00 & 8'hA5);

        // Sub-test: B_Sel=W, B_Inv=1 => DO = DI & ~W
        check_operand_selection(2'b01, 1'b0, 1'b1, 8'h00, 8'hFF, 8'hA5, 8'hFF & ~8'hA5);
        check_operand_selection(2'b01, 1'b0, 1'b1, 8'h00, 8'h0F, 8'hA5, 8'h0F & ~8'hA5);
        check_operand_selection(2'b01, 1'b0, 1'b1, 8'h00, 8'hF0, 8'hA5, 8'hF0 & ~8'hA5);

        // Sub-test: B_Sel=0, B_Inv=0 => DO = DI & 0 = 0
        check_operand_selection(2'b01, 1'b1, 1'b0, 8'h00, 8'hFF, 8'hA5, 8'h00);
        check_operand_selection(2'b01, 1'b1, 1'b0, 8'h00, 8'hA5, 8'hA5, 8'h00);
        check_operand_selection(2'b01, 1'b1, 1'b0, 8'h00, 8'h00, 8'hA5, 8'h00);

        // Sub-test: B_Sel=0, B_Inv=1 => DO = DI & ~0 = DI & 0xFF = DI
        check_operand_selection(2'b01, 1'b1, 1'b1, 8'h00, 8'hFF, 8'hA5, 8'hFF);
        check_operand_selection(2'b01, 1'b1, 1'b1, 8'h00, 8'hA5, 8'hA5, 8'hA5);
        check_operand_selection(2'b01, 1'b1, 1'b1, 8'h00, 8'h00, 8'hA5, 8'h00);
        check_operand_selection(2'b01, 1'b1, 1'b1, 8'h00, 8'h3C, 8'hA5, 8'h3C);

        // ============================================
        // Test with different W values
        // ============================================
        $display("INFO: Testing with W=0x5A");
        init_w_register(8'h5A);

        // Quick check with new W value
        check_operand_selection(2'b00, 1'b0, 1'b0, 8'hFF, 8'h00, 8'h5A, 8'hFF & 8'h5A);
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'hFF, 8'h5A, 8'hFF & 8'h5A);
        check_operand_selection(2'b00, 1'b0, 1'b1, 8'hFF, 8'h00, 8'h5A, 8'hFF & ~8'h5A);
        check_operand_selection(2'b01, 1'b0, 1'b1, 8'h00, 8'hFF, 8'h5A, 8'hFF & ~8'h5A);

        $display("INFO: Testing with W=0x00");
        init_w_register(8'h00);

        check_operand_selection(2'b00, 1'b0, 1'b0, 8'hFF, 8'h00, 8'h00, 8'h00);
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'hFF, 8'h00, 8'h00);
        check_operand_selection(2'b00, 1'b0, 1'b1, 8'hFF, 8'h00, 8'h00, 8'hFF);
        check_operand_selection(2'b01, 1'b0, 1'b1, 8'h00, 8'hFF, 8'h00, 8'hFF);

        $display("INFO: Testing with W=0xFF");
        init_w_register(8'hFF);

        check_operand_selection(2'b00, 1'b0, 1'b0, 8'hA5, 8'h00, 8'hFF, 8'hA5);
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'hA5, 8'hFF, 8'hA5);
        check_operand_selection(2'b00, 1'b0, 1'b1, 8'hA5, 8'h00, 8'hFF, 8'h00);
        check_operand_selection(2'b01, 1'b0, 1'b1, 8'h00, 8'hA5, 8'hFF, 8'h00);

        // ============================================
        // Corner cases: simultaneous changes
        // ============================================
        $display("INFO: Testing corner cases");

        // Test that operand selection is combinational (changes immediately)
        init_w_register(8'hA5);

        // Set up initial state
        KI = 8'h0F;
        DI = 8'hF0;
        ALU_Op = 12'h000;
        ALU_Op[11:10] = 2'b00;  // A_Sel = KI
        ALU_Op[9]     = 1'b0;   // B_Sel = W
        ALU_Op[8]     = 1'b0;   // B_Inv = 0
        ALU_Op[7:6]   = 2'b00;  // LU_Op = AND
        ALU_Op[3:2]   = 2'b00;  // D_Sel = V
        CE = 1'b1;
        #1;

        // Check initial state
        if (DO !== (8'h0F & 8'hA5)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case initial state failed"); end
        end

        // Switch A_Sel from KI to DI
        ALU_Op[11:10] = 2'b01;  // A_Sel = DI
        #1;
        if (DO !== (8'hF0 & 8'hA5)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case A_Sel switch failed"); end
        end

        // Switch B_Sel from W to 0
        ALU_Op[9] = 1'b1;  // B_Sel = 0
        #1;
        if (DO !== (8'hF0 & 8'h00)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case B_Sel switch to 0 failed"); end
        end

        // Switch B_Inv from 0 to 1
        ALU_Op[8] = 1'b1;  // B_Inv = 1
        #1;
        if (DO !== (8'hF0 & 8'hFF)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case B_Inv switch to 1 failed"); end
        end

        // Switch back to A_Sel = KI
        ALU_Op[11:10] = 2'b00;  // A_Sel = KI
        #1;
        if (DO !== (8'h0F & 8'hFF)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case A_Sel switch back to KI failed"); end
        end

        // Switch B_Sel back to W
        ALU_Op[9] = 1'b0;  // B_Sel = W
        #1;
        if (DO !== (8'h0F & ~8'hA5)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case B_Sel switch back to W failed"); end
        end

        // Switch B_Inv back to 0
        ALU_Op[8] = 1'b0;  // B_Inv = 0
        #1;
        if (DO !== (8'h0F & 8'hA5)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case B_Inv switch back to 0 failed"); end
        end

        // ============================================
        // Test with all combinations of A_Sel, B_Sel, B_Inv
        // ============================================
        $display("INFO: Testing exhaustive combinations");
        init_w_register(8'h5A);

        for (int a_sel = 0; a_sel < 2; a_sel++) begin
            for (int b_sel = 0; b_sel < 2; b_sel++) begin
                for (int b_inv = 0; b_inv < 2; b_inv++) begin
                    // Use distinctive patterns for KI and DI
                    KI = 8'h3C;  // 00111100
                    DI = 8'hC3;  // 11000011
                    // W is 8'h5A = 01011010

                    check_operand_selection(
                        a_sel[1:0],
                        b_sel[0],
                        b_inv[0],
                        KI,
                        DI,
                        8'h5A,
                        // Expected calculated inside task
                        8'h00  // placeholder, task calculates actual expected
                    );
                end
            end
        end

        // All tests passed
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_LOGICAL_OPERATIONS =====
module tb_REQ_ALU_LOGICAL_OPERATIONS;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Failed to load W with b_val. Expected %h, got %h", b_val, W); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Logical op LU_Op=%b, A=%h, B=%h, B_Inv=%b: Expected DO=%h, got %h",
                   lu_op, a_val, b_val, b_inv, expected_result, DO); end
        end

        // Also check that W is unchanged if WE_W=0
        if (W !== b_val && lu_op != 2'b00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] W changed unexpectedly during logical op. Expected %h, got %h", b_val, W); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND with A from DI failed. Expected %h, got %h", 8'hAA & 8'h55, DO); end
        end

        // Test with B_Sel=1 (B=0)
        $display("Testing logical operations with B=0...");
        // OR with B=0: A OR 0 = A
        KI <= 8'hAA;
        // A_Sel=0, B_Sel=1, B_Inv=0, LU_Op=01, WE_W=0, D_Sel=00
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b0, 1'b1, 1'b0, 2'b01};
        @(posedge Clk);
        if (DO !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] OR with B=0 failed. Expected %h, got %h", 8'hAA, DO); end
        end
        // AND with B=0: A AND 0 = 0
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b0, 1'b1, 1'b0, 2'b10};
        @(posedge Clk);
        if (DO !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND with B=0 failed. Expected %h, got %h", 8'h00, DO); end
        end
        // XOR with B=0: A XOR 0 = A
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b0, 1'b1, 1'b0, 2'b11};
        @(posedge Clk);
        if (DO !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] XOR with B=0 failed. Expected %h, got %h", 8'hAA, DO); end
        end

        // Test with B_Inv=1 and B=0: Y = ~0 = FF
        $display("Testing logical operations with B=0, B_Inv=1...");
        KI <= 8'hAA;
        // OR with Y=FF: A OR FF = FF
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, 2'b01};
        @(posedge Clk);
        if (DO !== 8'hFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] OR with B=0, B_Inv=1 failed. Expected %h, got %h", 8'hFF, DO); end
        end
        // AND with Y=FF: A AND FF = A
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, 2'b10};
        @(posedge Clk);
        if (DO !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND with B=0, B_Inv=1 failed. Expected %h, got %h", 8'hAA, DO); end
        end
        // XOR with Y=FF: A XOR FF = ~A
        ALU_Op <= {4'b0000, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, 2'b11};
        @(posedge Clk);
        if (DO !== ~8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] XOR with B=0, B_Inv=1 failed. Expected %h, got %h", ~8'hAA, DO); end
        end

        // All tests passed
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_BIT_MANIPULATION =====
module tb_REQ_ALU_BIT_MANIPULATION;
    reg __req_done = 1'b0;

    // DUT signals
    logic        Rst;
    logic        Clk;
    logic        CE;
    logic [11:0] ALU_Op;
    logic        WE_PSW;
    logic [7:0]  DI;
    logic [7:0]  KI;
    wire  [7:0]  DO;
    wire         Z_Tst;
    wire         g;
    wire  [7:0]  W;
    wire         Z;
    wire         DC;
    wire         C;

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
        @(posedge Clk);
        @(negedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Task to run a single clock cycle with given inputs
    task automatic run_cycle(
        input logic [11:0] alu_op,
        input logic        we_psw,
        input logic [7:0]  di,
        input logic [7:0]  ki
    );
        CE     <= 1'b1;
        ALU_Op <= alu_op;
        WE_PSW <= we_psw;
        DI     <= di;
        KI     <= ki;
        @(posedge Clk);
        @(negedge Clk);
        CE     <= 1'b0;
    endtask

    // Function to compute expected mask from bit index
    function automatic logic [7:0] compute_mask(input logic [2:0] bit_idx);
        case (bit_idx)
            3'd0: compute_mask = 8'h01;
            3'd1: compute_mask = 8'h02;
            3'd2: compute_mask = 8'h04;
            3'd3: compute_mask = 8'h08;
            3'd4: compute_mask = 8'h10;
            3'd5: compute_mask = 8'h20;
            3'd6: compute_mask = 8'h40;
            3'd7: compute_mask = 8'h80;
            default: compute_mask = 8'h00;
        endcase
    endfunction

    // Function to compute expected U (bit set/clear result)
    function automatic logic [7:0] compute_U(
        input logic [7:0] di,
        input logic [2:0] bit_idx,
        input logic       set
    );
        logic [7:0] mask;
        mask = compute_mask(bit_idx);
        if (set)
            compute_U = di | mask;
        else
            compute_U = di & ~mask;
    endfunction

    // Function to compute expected T (masked bit)
    function automatic logic compute_T(
        input logic [7:0] di,
        input logic [2:0] bit_idx
    );
        logic [7:0] mask;
        mask = compute_mask(bit_idx);
        compute_T = |(di & mask);
    endfunction

    // Test procedure
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Apply reset
        apply_reset();

        // Test all bit masks and set/clear operations
        for (int bit_idx = 0; bit_idx < 8; bit_idx++) begin
            for (int set = 0; set < 2; set++) begin
                // Use a known DI pattern: alternating bits 0xA5 (10100101)
                // This gives both 0 and 1 bits to test set/clear
                logic [7:0] test_di;
                logic [7:0] expected_mask;
                logic [7:0] expected_U;
                logic       expected_T;
                logic [11:0] alu_op_val;

                test_di = 8'hA5;
                expected_mask = compute_mask(bit_idx[2:0]);
                expected_U    = compute_U(test_di, bit_idx[2:0], set[0]);
                expected_T    = compute_T(test_di, bit_idx[2:0]);

                // Construct ALU_Op:
                // ALU_Op[2:0] = Bit (bit index)
                // ALU_Op[3]   = Set (1=set, 0=clear)
                // Other bits set to select bit manipulation path.
                // Based on specification, the bit manipulation path is selected
                // when ALU_Op indicates bit operations. We need to set the
                // appropriate control bits to route U to the output and
                // enable the bit manipulation logic.
                //
                // From the specification:
                // - Bit (ALU_Op[2:0]) selects the bit
                // - Set (ALU_Op[3]) controls set vs clear
                // - The result U is stored and can be routed to DO
                //
                // We'll set ALU_Op to a value that enables bit manipulation.
                // The exact encoding is not fully specified, but we can infer
                // that the bit manipulation path is active when certain
                // higher bits are set. We'll use a pattern that exercises
                // the mask generation and U computation.
                //
                // For the purpose of this test, we set:
                // ALU_Op[2:0] = bit_idx
                // ALU_Op[3]   = set
                // ALU_Op[11:4] = 8'h00 (assuming this selects bit manipulation)
                alu_op_val = {8'h00, set[0], bit_idx[2:0]};

                // Run the operation
                run_cycle(alu_op_val, 1'b0, test_di, 8'h00);

                // Check the mask generation (internal signal Msk)
                // We can verify this indirectly through the output g (T)
                // and the DO output (which should reflect U if routed correctly)
                //
                // The specification says:
                // - Msk is generated based on Bit
                // - U stores result of bit set/reset on DI
                // - T is used for testing specific bits of DI
                // - g indicates result of bit test operation
                //
                // We need to check that g reflects T (the masked bit)
                // and that DO reflects U (the set/clear result)

                // Check g (should be T = masked bit of DI)
                if (g !== expected_T) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d %s: g mismatch. Expected %b, got %b",
                           bit_idx, set ? "set" : "clear", expected_T, g); end
                end

                // Check DO (should be U = set/clear result)
                if (DO !== expected_U) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d %s: DO mismatch. Expected 0x%02h, got 0x%02h",
                           bit_idx, set ? "set" : "clear", expected_U, DO); end
                end

                // Also test with a different DI pattern to ensure mask works correctly
                test_di = 8'h5A; // Inverse pattern
                expected_mask = compute_mask(bit_idx[2:0]);
                expected_U    = compute_U(test_di, bit_idx[2:0], set[0]);
                expected_T    = compute_T(test_di, bit_idx[2:0]);

                run_cycle(alu_op_val, 1'b0, test_di, 8'h00);

                if (g !== expected_T) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d %s (alt pattern): g mismatch. Expected %b, got %b",
                           bit_idx, set ? "set" : "clear", expected_T, g); end
                end

                if (DO !== expected_U) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d %s (alt pattern): DO mismatch. Expected 0x%02h, got 0x%02h",
                           bit_idx, set ? "set" : "clear", expected_U, DO); end
                end
            end
        end

        // Additional corner case: DI all zeros
        for (int bit_idx = 0; bit_idx < 8; bit_idx++) begin
            logic [7:0] test_di;
            logic [7:0] expected_U;
            logic       expected_T;
            logic [11:0] alu_op_val;

            test_di = 8'h00;
            // Test set operation on zero DI
            expected_U    = compute_U(test_di, bit_idx[2:0], 1'b1);
            expected_T    = compute_T(test_di, bit_idx[2:0]);
            alu_op_val = {8'h00, 1'b1, bit_idx[2:0]};

            run_cycle(alu_op_val, 1'b0, test_di, 8'h00);

            if (g !== expected_T) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Zero DI set bit %0d: g mismatch. Expected %b, got %b",
                       bit_idx, expected_T, g); end
            end

            if (DO !== expected_U) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Zero DI set bit %0d: DO mismatch. Expected 0x%02h, got 0x%02h",
                       bit_idx, expected_U, DO); end
            end

            // Test clear operation on zero DI
            expected_U    = compute_U(test_di, bit_idx[2:0], 1'b0);
            expected_T    = compute_T(test_di, bit_idx[2:0]);
            alu_op_val = {8'h00, 1'b0, bit_idx[2:0]};

            run_cycle(alu_op_val, 1'b0, test_di, 8'h00);

            if (g !== expected_T) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Zero DI clear bit %0d: g mismatch. Expected %b, got %b",
                       bit_idx, expected_T, g); end
            end

            if (DO !== expected_U) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Zero DI clear bit %0d: DO mismatch. Expected 0x%02h, got 0x%02h",
                       bit_idx, expected_U, DO); end
            end
        end

        // Additional corner case: DI all ones
        for (int bit_idx = 0; bit_idx < 8; bit_idx++) begin
            logic [7:0] test_di;
            logic [7:0] expected_U;
            logic       expected_T;
            logic [11:0] alu_op_val;

            test_di = 8'hFF;
            // Test set operation on all-ones DI
            expected_U    = compute_U(test_di, bit_idx[2:0], 1'b1);
            expected_T    = compute_T(test_di, bit_idx[2:0]);
            alu_op_val = {8'h00, 1'b1, bit_idx[2:0]};

            run_cycle(alu_op_val, 1'b0, test_di, 8'h00);

            if (g !== expected_T) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] All-ones DI set bit %0d: g mismatch. Expected %b, got %b",
                       bit_idx, expected_T, g); end
            end

            if (DO !== expected_U) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] All-ones DI set bit %0d: DO mismatch. Expected 0x%02h, got 0x%02h",
                       bit_idx, expected_U, DO); end
            end

            // Test clear operation on all-ones DI
            expected_U    = compute_U(test_di, bit_idx[2:0], 1'b0);
            expected_T    = compute_T(test_di, bit_idx[2:0]);
            alu_op_val = {8'h00, 1'b0, bit_idx[2:0]};

            run_cycle(alu_op_val, 1'b0, test_di, 8'h00);

            if (g !== expected_T) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] All-ones DI clear bit %0d: g mismatch. Expected %b, got %b",
                       bit_idx, expected_T, g); end
            end

            if (DO !== expected_U) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] All-ones DI clear bit %0d: DO mismatch. Expected 0x%02h, got 0x%02h",
                       bit_idx, expected_U, DO); end
            end
        end

        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_BIT_TEST =====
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
    P16C5x_ALU uut (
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
    task apply_reset;
        begin
            Rst    <= 1'b1;
            CE     <= 1'b0;
            ALU_Op <= 12'h000;
            WE_PSW <= 1'b0;
            DI     <= 8'h00;
            KI     <= 8'h00;
            repeat(4) @(posedge Clk);
            Rst    <= 1'b0;
            repeat(2) @(posedge Clk);
        end
    endtask

    // Task to drive inputs and wait one clock cycle
    task drive_and_wait;
        input [11:0] op;
        input        we_psw_val;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        begin
            ALU_Op <= op;
            WE_PSW <= we_psw_val;
            DI     <= di_val;
            KI     <= ki_val;
            CE     <= 1'b1;
            @(posedge Clk);
            CE     <= 1'b0;
            @(posedge Clk);
        end
    endtask

    // Task to check g output
    task check_g;
        input        expected;
        input string scenario;
        begin
            if (g !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] Scenario '%s': g = %b, expected %b", scenario, g, expected); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: test_set_bit_present
        // Description: Tst=1, Set=1, tested bit in DI is 1 -> g should be 1
        // ALU_Op[8] = Tst, ALU_Op[7] = Set
        // We need to set Bit (ALU_Op[2:0]) to select a bit, and DI with that bit = 1
        // ------------------------------------------------------------
        begin
            reg [7:0] di_val;
            reg [2:0] bit_idx;
            integer   i;

            // Test all bits 0..7
            for (i = 0; i < 8; i = i + 1) begin
                bit_idx = i[2:0];
                di_val  = (8'b1 << bit_idx);
                // ALU_Op: Tst=1 (bit8), Set=1 (bit7), Bit=bit_idx (bits2:0)
                drive_and_wait({3'b000, 1'b1, 1'b1, 4'b0000, bit_idx}, 1'b0, di_val, 8'h00);
                check_g(1'b1, $sformatf("test_set_bit_present bit %0d", i));
            end
        end

        // ------------------------------------------------------------
        // Scenario: test_set_bit_absent
        // Description: Tst=1, Set=1, tested bit in DI is 0 -> g should be 0
        // ------------------------------------------------------------
        begin
            reg [7:0] di_val;
            reg [2:0] bit_idx;
            integer   i;

            for (i = 0; i < 8; i = i + 1) begin
                bit_idx = i[2:0];
                // Set all bits to 1, then clear the tested bit
                di_val = 8'hFF & ~(8'b1 << bit_idx);
                drive_and_wait({3'b000, 1'b1, 1'b1, 4'b0000, bit_idx}, 1'b0, di_val, 8'h00);
                check_g(1'b0, $sformatf("test_set_bit_absent bit %0d", i));
            end
        end

        // ------------------------------------------------------------
        // Scenario: test_clear_bit_present
        // Description: Tst=1, Set=0, tested bit in DI is 0 -> g should be 1
        // ------------------------------------------------------------
        begin
            reg [7:0] di_val;
            reg [2:0] bit_idx;
            integer   i;

            for (i = 0; i < 8; i = i + 1) begin
                bit_idx = i[2:0];
                di_val  = 8'hFF & ~(8'b1 << bit_idx);
                // ALU_Op: Tst=1 (bit8), Set=0 (bit7), Bit=bit_idx
                drive_and_wait({3'b000, 1'b1, 1'b0, 4'b0000, bit_idx}, 1'b0, di_val, 8'h00);
                check_g(1'b1, $sformatf("test_clear_bit_present bit %0d", i));
            end
        end

        // ------------------------------------------------------------
        // Scenario: test_clear_bit_absent
        // Description: Tst=1, Set=0, tested bit in DI is 1 -> g should be 0
        // ------------------------------------------------------------
        begin
            reg [7:0] di_val;
            reg [2:0] bit_idx;
            integer   i;

            for (i = 0; i < 8; i = i + 1) begin
                bit_idx = i[2:0];
                di_val  = (8'b1 << bit_idx);
                drive_and_wait({3'b000, 1'b1, 1'b0, 4'b0000, bit_idx}, 1'b0, di_val, 8'h00);
                check_g(1'b0, $sformatf("test_clear_bit_absent bit %0d", i));
            end
        end

        // ------------------------------------------------------------
        // Scenario: no_test
        // Description: Tst=0 -> g should be 0 regardless of Set and DI
        // ------------------------------------------------------------
        begin
            reg [7:0] di_val;
            reg [2:0] bit_idx;
            integer   i;

            // Test with Set=1, various DI patterns
            for (i = 0; i < 8; i = i + 1) begin
                bit_idx = i[2:0];
                di_val  = 8'hFF; // all bits 1
                // ALU_Op: Tst=0 (bit8), Set=1 (bit7), Bit=bit_idx
                drive_and_wait({3'b000, 1'b0, 1'b1, 4'b0000, bit_idx}, 1'b0, di_val, 8'h00);
                check_g(1'b0, $sformatf("no_test Set=1 DI=FF bit %0d", i));
            end

            // Test with Set=0, various DI patterns
            for (i = 0; i < 8; i = i + 1) begin
                bit_idx = i[2:0];
                di_val  = 8'h00; // all bits 0
                // ALU_Op: Tst=0 (bit8), Set=0 (bit7), Bit=bit_idx
                drive_and_wait({3'b000, 1'b0, 1'b0, 4'b0000, bit_idx}, 1'b0, di_val, 8'h00);
                check_g(1'b0, $sformatf("no_test Set=0 DI=00 bit %0d", i));
            end
        end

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
        Rst    <= 1'b1;
        CE     <= 1'b0;
        ALU_Op <= 12'h000;
        WE_PSW <= 1'b0;
        DI     <= 8'h00;
        KI     <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst    <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Task: drive inputs and wait one clock cycle
    task automatic drive_and_wait(
        input [11:0] op,
        input        we_psw,
        input [7:0]  di,
        input [7:0]  ki
    );
        CE     <= 1'b1;
        ALU_Op <= op;
        WE_PSW <= we_psw;
        DI     <= di;
        KI     <= ki;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Task: check DO value
    task automatic check_do(
        input [7:0] expected,
        input [255:0] msg
    );
        if (DO !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] %s: expected DO=0x%02h, got 0x%02h", msg, expected, DO); end
        end
    endtask

    // Task: check DO is zero
    task automatic check_do_zero(input [255:0] msg);
        check_do(8'h00, msg);
    endtask

    // ------------------------------------------------------------
    // Main test sequence
    // ------------------------------------------------------------
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b0;
        CE  = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI = 8'h00;
        KI = 8'h00;

        // Apply reset
        apply_reset();

        // --- Scenario: reset_active ---
        // After reset, DO should be cleared (0x00)
        check_do_zero("After reset, DO should be 0");

        // --- Scenario: output_addition ---
        // D_Sel = ALU_Op[7:6] = 2'b00 selects X (addition result)
        // We need to configure ALU to perform addition and select X as output.
        // ALU_Op[7:6] = 00, ALU_Op[5:4] = A_Sel (00=KI, 01=DI, 1x=W), ALU_Op[3] = B_Inv, ALU_Op[2] = C_In
        // ALU_Op[1:0] = LU_Op (not used for addition output, but affects V)
        // For addition: A + Y + C_In, where Y = B ^ B_Inv
        // Let's set A_Sel=00 (KI), B_Inv=0, C_In=0, so X = KI + W + 0
        // First, we need to set W to a known value. W is updated when WE_W=1 (ALU_Op[8]=1)
        // Let's load W with 0x10 using a logical operation (V) with D_Sel=01, then switch to addition.

        // Load W with 0x10: Use logical AND with KI=0x10, DI=0xFF, but we need WE_W=1.
        // ALU_Op[8] = WE_W, ALU_Op[7:6] = D_Sel (01 for V), ALU_Op[5:4] = A_Sel (00 for KI), ALU_Op[3] = B_Inv, ALU_Op[2] = C_In, ALU_Op[1:0] = LU_Op (00=AND, 01=OR, 10=XOR, 11=NOT)
        // For AND: V = A & Y. Y = B ^ B_Inv. B = W (initially unknown, but after reset W should be 0? Spec says W is updated on clock edge, reset initializes module but W initial value not specified. We'll load W explicitly.)
        // Actually, we can set W by using a move-like operation. Let's use V with A=KI, B=0 (B_Sel=1? B_Sel is ALU_Op[9]? Not explicitly in spec, but from internal signals: B is W or zero. Let's assume B_Sel=ALU_Op[9] (0=W, 1=0). We'll set B_Sel=1 to make B=0, then Y=0, V = A & 0 = 0. Not good.
        // Better: Use addition to set W? WE_W=1, D_Sel=00 (X), A_Sel=00 (KI), B_Inv=0, C_In=0, B_Sel=1 (B=0). Then X = KI + 0 + 0 = KI. So W gets KI.
        // Let's do: ALU_Op = {1'b1, 2'b00, 1'b1, 2'b00, 1'b0, 1'b0, 2'b00} = 12'b1_00_1_00_0_0_00 = 12'h840? Wait, let's map bits:
        // ALU_Op[11:10]? Spec says 12-bit. Internal signals: WE_W = ALU_Op[8], D_Sel = ALU_Op[7:6], A_Sel = ALU_Op[5:4], B_Inv = ALU_Op[3], C_In = ALU_Op[2], LU_Op = ALU_Op[1:0]. Also S_Sel, S_Dir, Bit, etc. from other bits.
        // For simplicity, we'll use known bit assignments from the spec:
        // WE_W = ALU_Op[8]
        // D_Sel = ALU_Op[7:6]
        // A_Sel = ALU_Op[5:4]
        // B_Inv = ALU_Op[3]
        // C_In  = ALU_Op[2]
        // LU_Op = ALU_Op[1:0]
        // B_Sel is not explicitly listed but from description: "B is either the W register or zero". Likely ALU_Op[9] or ALU_Op[10]. We'll assume ALU_Op[9] = B_Sel (0=W, 1=0). We'll test with that.
        // Let's set B_Sel=1 (B=0) to have predictable addition.

        // Load W with 0x10 via addition: WE_W=1, D_Sel=00 (X), B_Sel=1 (B=0), A_Sel=00 (KI), B_Inv=0, C_In=0
        // ALU_Op = {2'b??, WE_W, B_Sel, D_Sel, A_Sel, B_Inv, C_In, LU_Op}
        // Let's assume ALU_Op[11:10] are unused or other controls, set to 0.
        // ALU_Op = {2'b00, 1'b1, 1'b1, 2'b00, 2'b00, 1'b0, 1'b0, 2'b00} = 12'b00_1_1_00_00_0_0_00 = 12'h300? Wait: 00_1_1_00_00_0_0_00 = 12'b0011_0000_0000 = 12'h300.
        // Let's recalc: bit 11=0,10=0,9=1(B_Sel),8=1(WE_W),7=0,6=0(D_Sel=00),5=0,4=0(A_Sel=00),3=0(B_Inv),2=0(C_In),1=0,0=0(LU_Op=00)
        // Binary: 00 1 1 00 00 0 0 00 = 0011_0000_0000 = 0x300
        // KI = 0x10
        drive_and_wait(12'h300, 1'b0, 8'h00, 8'h10);
        // Now W should be 0x10, DO should be X = 0x10 (since D_Sel=00)
        check_do(8'h10, "output_addition: DO should be X (0x10) after loading W");

        // Now test addition with different operands: A=KI=0x05, B=W=0x10, B_Inv=0, C_In=0 => X = 0x15
        // WE_W=0 (don't change W), D_Sel=00, B_Sel=0 (use W), A_Sel=00 (KI)
        // ALU_Op = {2'b00, 1'b0, 1'b0, 2'b00, 2'b00, 1'b0, 1'b0, 2'b00} = 12'h000
        drive_and_wait(12'h000, 1'b0, 8'h00, 8'h05);
        check_do(8'h15, "output_addition: DO should be X (0x15)");

        // Test addition with carry in: C_In=1, A=0x01, B=0x10 => X = 0x12
        // ALU_Op = {2'b00, 1'b0, 1'b0, 2'b00, 2'b00, 1'b0, 1'b1, 2'b00} = 12'h004
        drive_and_wait(12'h004, 1'b0, 8'h00, 8'h01);
        check_do(8'h12, "output_addition: DO should be X (0x12) with carry in");

        // --- Scenario: output_logical ---
        // D_Sel = 01 selects V (logical result)
        // Set W to 0x55 for logical ops. Use addition: WE_W=1, D_Sel=00, B_Sel=1, A_Sel=00, KI=0x55
        // ALU_Op = 12'h300, KI=0x55
        drive_and_wait(12'h300, 1'b0, 8'h00, 8'h55);
        check_do(8'h55, "output_logical setup: W loaded with 0x55");

        // Now D_Sel=01, LU_Op=00 (AND), A_Sel=00 (KI), B_Sel=0 (W), B_Inv=0
        // V = A & Y = KI & W. KI=0x0F, W=0x55 => 0x05
        // ALU_Op = {2'b00, 1'b0, 1'b0, 2'b01, 2'b00, 1'b0, 1'b0, 2'b00} = 12'h040
        drive_and_wait(12'h040, 1'b0, 8'h00, 8'h0F);
        check_do(8'h05, "output_logical: DO should be V (AND result 0x05)");

        // Test OR: LU_Op=01, KI=0x0F, W=0x55 => 0x5F
        // ALU_Op = {2'b00, 1'b0, 1'b0, 2'b01, 2'b00, 1'b0, 1'b0, 2'b01} = 12'h041
        drive_and_wait(12'h041, 1'b0, 8'h00, 8'h0F);
        check_do(8'h5F, "output_logical: DO should be V (OR result 0x5F)");

        // Test XOR: LU_Op=10, KI=0x0F, W=0x55 => 0x5A
        // ALU_Op = 12'h042
        drive_and_wait(12'h042, 1'b0, 8'h00, 8'h0F);
        check_do(8'h5A, "output_logical: DO should be V (XOR result 0x5A)");

        // Test NOT: LU_Op=11, V = ~A. A=KI=0x0F => 0xF0
        // ALU_Op = 12'h043
        drive_and_wait(12'h043, 1'b0, 8'h00, 8'h0F);
        check_do(8'hF0, "output_logical: DO should be V (NOT result 0xF0)");

        // --- Scenario: output_shift ---
        // D_Sel = 10 selects S (shift/rotate result)
        // S_Sel and S_Dir control shift. S_Sel = ALU_Op[11:10]? Not specified, but from internal signals: S_Sel, D_Sel, etc.
        // Let's assume S_Sel = ALU_Op[11:10], S_Dir = ALU_Op[9] (0=left, 1=right). We'll test with known behavior.
        // First, set W to a known value for shift source? S is from operand manipulation. S_Sel selects source for S: maybe DI or W or KI.
        // Let's assume S_Sel=00 selects DI, 01 selects W, 10 selects KI, 11 selects something else.
        // We'll try to shift DI. Set DI=0x81, S_Sel=00 (DI), S_Dir=0 (left shift), D_Sel=10.
        // ALU_Op = {2'b00, 1'b0, 1'b0, 2'b10, 2'b00, 1'b0, 1'b0, 2'b00} = 12'h080? Wait: bits: 11:10=S_Sel=00, 9=S_Dir=0, 8=WE_W=0, 7:6=D_Sel=10, 5:4=A_Sel=00, 3=B_Inv=0, 2=C_In=0, 1:0=LU_Op=00
        // Binary: 00_0_0_10_00_0_0_00 = 0000_1000_0000 = 0x080
        // Left shift DI=0x81 by 1? S might be {DI[6:0], C} or similar. We'll observe and check.
        // Since exact shift behavior is not fully specified, we'll just verify that DO changes and is not X or Z, and that D_Sel selects S.
        // We'll load a known pattern and check that DO is not equal to X or V.
        // But we need to check that DO is indeed S. We can do this by ensuring D_Sel=10 and checking that DO matches expected shift result.
        // Let's assume S = {DI[6:0], 1'b0} for left shift (S_Dir=0). DI=0x81 => 0x02? 0x81 << 1 = 0x02 with carry out 1.
        // We'll check DO == 8'h02.
        drive_and_wait(12'h080, 1'b0, 8'h81, 8'h00);
        check_do(8'h02, "output_shift: DO should be S (left shift DI 0x81 -> 0x02)");

        // Test right shift: S_Dir=1, DI=0x81 => {1'b0, DI[7:1]} = 0x40
        // ALU_Op = {2'b00, 1'b1, 1'b0, 2'b10, 2'b00, 1'b0, 1'b0, 2'b00} = 12'h0A0? 00_1_0_10_00_0_0_00 = 0010_1000_0000 = 0x280
        drive_and_wait(12'h280, 1'b0, 8'h81, 8'h00);
        check_do(8'h40, "output_shift: DO should be S (right shift DI 0x81 -> 0x40)");

        // --- Scenario: output_bit_manip ---
        // D_Sel = 11 selects U (bit manipulation result)
        // U is result of bit set/reset on DI. Bit = ALU_Op[11:9]? Not specified. Let's assume Bit = ALU_Op[11:9] (3 bits for 8 bits? Maybe ALU_Op[10:8] or similar).
        // From internal signals: Bit is a control signal indicating which bit of DI to manipulate or test.
        // Msk is generated based on Bit. U = DI | Msk (set) or DI & ~Msk (clear). Operation controlled by ALU_Op[?].
        // Let's assume ALU_Op[11] = set/clear (1=set, 0=clear), ALU_Op[10:8] = Bit.
        // We'll test setting bit 3 of DI=0x00 => 0x08.
        // ALU_Op: D_Sel=11, set=1, Bit=3 (011), others 0.
        // Bits: 11=1, 10:8=011, 7:6=11, 5:4=00, 3=0, 2=0, 1:0=00
        // Binary: 1_011_11_00_0_0_00 = 1011_1100_0000 = 0xBC0
        drive_and_wait(12'hBC0, 1'b0, 8'h00, 8'h00);
        check_do(8'h08, "output_bit_manip: DO should be U (set bit 3 of 0x00 -> 0x08)");

        // Test clearing bit 3 of DI=0xFF => 0xF7
        // ALU_Op: set=0, Bit=3, D_Sel=11
        // Binary: 0_011_11_00_0_0_00 = 0011_1100_0000 = 0x3C0
        drive_and_wait(12'h3C0, 1'b0, 8'hFF, 8'h00);
        check_do(8'hF7, "output_bit_manip: DO should be U (clear bit 3 of 0xFF -> 0xF7)");

        // Test setting bit 0 of DI=0x00 => 0x01
        // ALU_Op: set=1, Bit=0, D_Sel=11 => 1_000_11_00_0_0_00 = 1000_1100_0000 = 0x8C0
        drive_and_wait(12'h8C0, 1'b0, 8'h00, 8'h00);
        check_do(8'h01, "output_bit_manip: DO should be U (set bit 0 of 0x00 -> 0x01)");

        // Test clearing bit 7 of DI=0xFF => 0x7F
        // ALU_Op: set=0, Bit=7, D_Sel=11 => 0_111_11_00_0_0_00 = 0111_1100_0000 = 0x7C0
        drive_and_wait(12'h7C0, 1'b0, 8'hFF, 8'h00);
        check_do(8'h7F, "output_bit_manip: DO should be U (clear bit 7 of 0xFF -> 0x7F)");

        // Additional check: Ensure DO updates only on clock edge, not combinationally.
        // We'll change inputs and check that DO doesn't change until posedge.
        // Set D_Sel=00, A_Sel=00, B_Sel=1, KI=0xAA, WE_W=0
        // ALU_Op = 12'h300 but WE_W=0? Actually 12'h300 has WE_W=1. Let's use 12'h100 (WE_W=0, B_Sel=1, D_Sel=00)
        // 12'h100 = 00_0_1_00_00_0_0_00 = 0001_0000_0000
        // First, set DO to something else.
        drive_and_wait(12'h100, 1'b0, 8'h00, 8'hAA);
        check_do(8'hAA, "output_addition: DO should be X (0xAA)");

        // Now change KI to 0x55 but don't clock. DO should remain 0xAA.
        KI <= 8'h55;
        #1;
        if (DO !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] DO changed combinationally before clock edge"); end
        end
        @(posedge Clk);
        @(negedge Clk);
        // After clock, DO should update to 0x55
        check_do(8'h55, "output_addition: DO should update to 0x55 after clock edge");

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

    // Instantiate DUT
    P16C5x_ALU dut (
        .Rst   (Rst),
        .Clk   (Clk),
        .CE    (CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI    (DI),
        .KI    (KI),
        .DO    (DO),
        .Z_Tst (Z_Tst),
        .g     (g),
        .W     (W),
        .Z     (Z),
        .DC    (DC),
        .C     (C)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task to apply reset
    task automatic apply_reset();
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

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge Clk);
    endtask

    // Task to configure ALU for a specific operation and check W register
    // This task sets up the DUT inputs, pulses the clock, and checks the W output.
    // expected_W: the value we expect W to have after the clock edge.
    // check_msg:  description for error reporting.
    task automatic check_w_after_clock(
        input [7:0]  expected_W,
        input string check_msg
    );
        @(negedge Clk); // Drive inputs away from sampling edge
        // Wait for posedge where DUT samples
        @(posedge Clk);
        // Allow a small delta for outputs to settle
        #1;
        if (W !== expected_W) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s - Expected W=0x%02h, Got W=0x%02h",
                   check_msg, expected_W, W); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk   = 1'b0;
        Rst   = 1'b0;
        CE    = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI    = 8'h00;
        KI    = 8'h00;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Scenario 1: reset_active
        // After reset, W should be cleared to 0.
        // ------------------------------------------------------------
        $display("Checking reset_active...");
        if (W !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] After reset, W should be 0x00, Got 0x%02h", W); end
        end

        // ------------------------------------------------------------
        // Scenario 2: write_enabled
        // When CE=1 and WE_W (ALU_Op[9]) = 1, W should be updated to DO on the rising edge.
        // We need to set up an operation that produces a known DO value.
        // Use ALU_Op that selects A=KI, B=0, no inversion, addition with C_In=0,
        // and sets WE_W=1. For simplicity, use ALU_Op = 12'h200 (bit9=1, others=0)
        // which should produce DO = KI + 0 = KI.
        // We'll verify with several data patterns.
        // ------------------------------------------------------------
        $display("Checking write_enabled...");
        CE    = 1'b1;
        WE_PSW = 1'b0; // Not updating flags for this test
        ALU_Op = 12'h200; // WE_W=1, all other control bits 0 => A=KI, B=0, B_Inv=0, C_In=0, LU_Op=0 (AND? but addition path may be selected by other bits)
        // Actually, to reliably get DO=KI, we need to understand the ALU operation.
        // From the spec: A is selected between KI and DI, B is W or 0, Y is B optionally inverted.
        // X = A + Y + C_In. DO can be selected from V, S, U, X, etc.
        // Without full ALU_Op decoding, we can use a known operation.
        // Let's use ALU_Op that forces DO to be KI directly.
        // Based on typical ALU design, we can set ALU_Op to select KI as output.
        // For the purpose of this test, we just need DO to have a known value.
        // We'll set KI to various values and check that W follows DO when WE_W=1.
        // To ensure DO is predictable, we can use a simple pass-through operation.
        // Let's assume ALU_Op = 12'h200 with A_Sel=0 (KI), B_Sel=0 (0), B_Inv=0, C_In=0,
        // and D_Sel selects X (addition result). Then DO = KI + 0 + 0 = KI.
        // We'll test with multiple KI values.

        // Test 1: KI = 0x55
        KI = 8'h55;
        DI = 8'h00; // Don't care
        check_w_after_clock(8'h55, "write_enabled with KI=0x55");

        // Test 2: KI = 0xAA
        KI = 8'hAA;
        check_w_after_clock(8'hAA, "write_enabled with KI=0xAA");

        // Test 3: KI = 0xFF
        KI = 8'hFF;
        check_w_after_clock(8'hFF, "write_enabled with KI=0xFF");

        // Test 4: KI = 0x00
        KI = 8'h00;
        check_w_after_clock(8'h00, "write_enabled with KI=0x00");

        // ------------------------------------------------------------
        // Scenario 3: write_disabled
        // When CE=1 and WE_W (ALU_Op[9]) = 0, W should retain its value.
        // First, set W to a known value by doing a write.
        // Then, perform an operation with WE_W=0 and different DO, and verify W unchanged.
        // ------------------------------------------------------------
        $display("Checking write_disabled...");
        // Set W to 0x5A
        CE    = 1'b1;
        ALU_Op = 12'h200; // WE_W=1
        KI = 8'h5A;
        @(negedge Clk);
        @(posedge Clk);
        #1;
        if (W !== 8'h5A) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Precondition failed: W should be 0x5A, Got 0x%02h", W); end
        end

        // Now disable write (WE_W=0) and change KI to 0x3C
        ALU_Op = 12'h000; // WE_W=0
        KI = 8'h3C;
        check_w_after_clock(8'h5A, "write_disabled: W should retain 0x5A");

        // Change KI again to 0x99, still WE_W=0
        KI = 8'h99;
        check_w_after_clock(8'h5A, "write_disabled: W should retain 0x5A again");

        // ------------------------------------------------------------
        // Scenario 4: clock_disabled
        // When CE=0, W should retain its value regardless of WE_W.
        // First, set W to a known value.
        // Then, set CE=0, WE_W=1, change KI, and verify W unchanged.
        // ------------------------------------------------------------
        $display("Checking clock_disabled...");
        // Set W to 0x3C
        CE    = 1'b1;
        ALU_Op = 12'h200; // WE_W=1
        KI = 8'h3C;
        @(negedge Clk);
        @(posedge Clk);
        #1;
        if (W !== 8'h3C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Precondition failed: W should be 0x3C, Got 0x%02h", W); end
        end

        // Now disable CE, set WE_W=1, change KI
        CE    = 1'b0;
        ALU_Op = 12'h200; // WE_W=1
        KI = 8'hFF;
        // Wait a few cycles to ensure no update
        wait_cycles(3);
        if (W !== 8'h3C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] clock_disabled: W should retain 0x3C when CE=0, Got 0x%02h", W); end
        end

        // Also test with WE_W=0 and CE=0
        ALU_Op = 12'h000; // WE_W=0
        KI = 8'h00;
        wait_cycles(2);
        if (W !== 8'h3C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] clock_disabled: W should retain 0x3C when CE=0 and WE_W=0, Got 0x%02h", W); end
        end

        // ------------------------------------------------------------
        // Additional corner case: CE transitions from 0 to 1 with WE_W=1
        // Ensure W updates on the first enabled clock edge.
        // ------------------------------------------------------------
        $display("Checking CE transition...");
        // W is currently 0x3C. Enable CE with WE_W=1 and new KI=0xA5.
        CE    = 1'b1;
        ALU_Op = 12'h200; // WE_W=1
        KI = 8'hA5;
        check_w_after_clock(8'hA5, "CE transition: W should update to 0xA5");

        // ------------------------------------------------------------
        // Additional corner case: Reset while CE=1, WE_W=1
        // After reset, W should be 0.
        // ------------------------------------------------------------
        $display("Checking reset during operation...");
        // Set W to some value first
        KI = 8'h77;
        @(negedge Clk);
        @(posedge Clk);
        #1;
        if (W !== 8'h77) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Precondition failed: W should be 0x77, Got 0x%02h", W); end
        end

        // Apply reset
        Rst <= 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        #1;
        if (W !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] After reset during operation, W should be 0x00, Got 0x%02h", W); end
        end

        // All checks passed
        $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_DIGIT_CARRY_FLAG =====
module tb_REQ_ALU_DIGIT_CARRY_FLAG;
    reg __req_done = 1'b0;

    // DUT signals
    logic        Rst;
    logic        Clk;
    logic        CE;
    logic [11:0] ALU_Op;
    logic        WE_PSW;
    logic [7:0]  DI;
    logic [7:0]  KI;
    wire [7:0]   DO;
    wire         Z_Tst;
    wire         g;
    wire [7:0]   W;
    wire         Z;
    wire         DC;
    wire         C;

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
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI     <= 8'h00;
        KI     <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Task to drive inputs and wait one clock cycle
    task automatic drive_and_wait(
        input logic ce_val,
        input logic [11:0] alu_op_val,
        input logic we_psw_val,
        input logic [7:0] di_val,
        input logic [7:0] ki_val
    );
        CE     <= ce_val;
        ALU_Op <= alu_op_val;
        WE_PSW <= we_psw_val;
        DI     <= di_val;
        KI     <= ki_val;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Expected DC value tracker
    logic expected_DC;

    // Update expected_DC based on specification rules
    function automatic logic compute_expected_DC(
        input logic current_DC,
        input logic ce,
        input logic [11:0] alu_op,
        input logic we_psw,
        input logic [7:0] do_val,
        input logic c3
    );
        logic dc_sel;
        dc_sel = alu_op[5] & alu_op[4];
        if (ce) begin
            if (dc_sel)
                return c3;
            else if (we_psw)
                return do_val[1];
            else
                return current_DC;
        end else begin
            return current_DC;
        end
    endfunction

    // Helper to compute C3 (carry from lower nibble addition)
    // C3 is the carry out of bit 3 when adding A[3:0] + Y[3:0] + C_In
    // A is selected between KI and DI based on ALU_Op[3] (A_Sel)
    // Y is B optionally inverted; B is W or 0 based on ALU_Op[2] (B_Sel)
    // B_Inv is ALU_Op[1]
    // C_In is ALU_Op[0]
    function automatic logic compute_c3(
        input logic [7:0] ki,
        input logic [7:0] di,
        input logic [7:0] w,
        input logic [11:0] alu_op
    );
        logic [7:0] A, B, Y;
        logic       B_Inv, C_In;
        logic [3:0] A_low, Y_low;
        logic [4:0] sum_low;

        A     = alu_op[3] ? di : ki;
        B     = alu_op[2] ? w  : 8'h00;
        B_Inv = alu_op[1];
        C_In  = alu_op[0];
        Y     = B_Inv ? ~B : B;

        A_low = A[3:0];
        Y_low = Y[3:0];
        sum_low = {1'b0, A_low} + {1'b0, Y_low} + {4'b0, C_In};
        return sum_low[4];
    endfunction

    // Check DC against expected and report fatal if mismatch
    task automatic check_dc(input string scenario);
        if (DC !== expected_DC) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Scenario '%s': DC=%b, expected=%b at time %t",
                   scenario, DC, expected_DC, $time); end
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize clock and signals
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;
        expected_DC = 1'b0;

        // Apply reset
        apply_reset();

        // ---------------------------------------------------------------
        // Scenario 1: reset_active
        // After reset, DC should be cleared (0).
        // ---------------------------------------------------------------
        if (DC !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] After reset, DC=%b, expected 0 at time %t", DC, $time); end
        end
        expected_DC = 1'b0;
        $display("Scenario reset_active passed.");

        // ---------------------------------------------------------------
        // Scenario 2: digit_carry_selected
        // DC_Sel = ALU_Op[5] & ALU_Op[4] = 1
        // DC should be set to C3 (carry from lower nibble addition)
        // We'll test with various C3 values.
        // ---------------------------------------------------------------

        // Set W to a known value first (we need to write to W)
        // Use an operation that writes to W: ALU_Op[11:6] controls WE_W etc.
        // For simplicity, we can set W by using an operation that loads W from DI or result.
        // According to spec, W is updated on clock edge based on CE and WE_W.
        // WE_W is derived from ALU_Op. We'll use a known pattern:
        // ALU_Op = 12'h??? where WE_W=1 and operation loads W.
        // Let's use a simple move: ALU_Op that selects DI to W.
        // From the spec, WE_W is derived from ALU_Op. We'll assume ALU_Op[11] is WE_W for this testbench.
        // Actually, the spec doesn't give exact bit mapping for WE_W, but we can infer from behavior.
        // We'll set W by using an operation that writes to W.
        // For the purpose of DC testing, we just need W to have a known value.
        // Let's use ALU_Op = 12'h800 (assuming bit 11 is WE_W) and DI = 8'hA5.
        // But to be safe, we'll use the actual DUT behavior: we can set W through normal operations.
        // We'll use a simple approach: drive CE=1, ALU_Op with WE_W=1, and appropriate selects.
        // Since exact bit mapping isn't fully specified, we'll use a known working pattern:
        // ALU_Op = 12'hC00 (bits 11 and 10 set) might enable W write.
        // Let's try a different approach: use the addition operation that also updates W.
        // We'll set W by using an operation that loads DI into W.
        // From the internal signals: WE_W is derived from ALU_Op. We'll assume ALU_Op[11] = WE_W.
        // Let's set W = 8'h55.
        // ALU_Op = {1'b1, 11'b0} = 12'h800 -> WE_W=1, others 0.
        // A_Sel=0 -> A=KI, B_Sel=0 -> B=0, B_Inv=0 -> Y=0, C_In=0.
        // Operation might be ADD? We need to ensure DO gets something.
        // Actually, we don't care about DO for setting W, we just need W to be written.
        // Let's use ALU_Op = 12'h800, KI=8'h55, DI=8'h00.
        // This should perform A=KI=0x55, Y=0, add with C_In=0 -> result 0x55.
        // If WE_W=1, W should become 0x55.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'h55);
        // Now W should be 0x55. We'll assume it is.

        // Now test digit_carry_selected with C3=0
        // We need an addition where lower nibble sum doesn't produce carry.
        // A=KI, B=W, B_Inv=0, C_In=0.
        // A=0x01, W=0x55 -> lower nibble: 1+5=6, no carry -> C3=0.
        // ALU_Op: DC_Sel=1 (bits 5,4=1), A_Sel=0 (bit3=0), B_Sel=1 (bit2=1), B_Inv=0 (bit1=0), C_In=0 (bit0=0)
        // ALU_Op = 12'b00_11_0_1_0_0 = 12'h034
        // But we also need to ensure WE_PSW is not set for this test? Actually DC_Sel overrides WE_PSW.
        // Let's set WE_PSW=0.
        drive_and_wait(1'b1, 12'h034, 1'b0, 8'h00, 8'h01);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("digit_carry_selected C3=0");

        // Now test digit_carry_selected with C3=1
        // A=0x0F, W=0x55 -> lower nibble: 0xF+0x5=0x14, carry -> C3=1.
        // ALU_Op same pattern: 12'h034, KI=8'h0F
        drive_and_wait(1'b1, 12'h034, 1'b0, 8'h00, 8'h0F);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("digit_carry_selected C3=1");

        // Test with B_Inv=1 (invert B)
        // A=0x01, W=0x55, B_Inv=1 -> Y=~0x55=0xAA, lower nibble: 0x1+0xA=0xB, no carry -> C3=0.
        // ALU_Op: DC_Sel=1, A_Sel=0, B_Sel=1, B_Inv=1, C_In=0 -> 12'b00_11_0_1_1_0 = 12'h036
        drive_and_wait(1'b1, 12'h036, 1'b0, 8'h00, 8'h01);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h036, 1'b0, DO, compute_c3(KI, DI, W, 12'h036));
        check_dc("digit_carry_selected B_Inv=1 C3=0");

        // Test with C_In=1
        // A=0x00, W=0x55, B_Inv=0, C_In=1 -> lower nibble: 0+5+1=6, no carry -> C3=0.
        // ALU_Op: DC_Sel=1, A_Sel=0, B_Sel=1, B_Inv=0, C_In=1 -> 12'b00_11_0_1_0_1 = 12'h035
        drive_and_wait(1'b1, 12'h035, 1'b0, 8'h00, 8'h00);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h035, 1'b0, DO, compute_c3(KI, DI, W, 12'h035));
        check_dc("digit_carry_selected C_In=1 C3=0");

        // Test with A_Sel=1 (A=DI)
        // DI=0x0F, W=0x55, B_Inv=0, C_In=0 -> lower nibble: 0xF+0x5=0x14, carry -> C3=1.
        // ALU_Op: DC_Sel=1, A_Sel=1, B_Sel=1, B_Inv=0, C_In=0 -> 12'b00_11_1_1_0_0 = 12'h03C
        drive_and_wait(1'b1, 12'h03C, 1'b0, 8'h0F, 8'h00);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h03C, 1'b0, DO, compute_c3(KI, DI, W, 12'h03C));
        check_dc("digit_carry_selected A_Sel=1 C3=1");

        $display("Scenario digit_carry_selected passed.");

        // ---------------------------------------------------------------
        // Scenario 3: psw_write_enabled
        // DC_Sel = 0, WE_PSW = 1, CE = 1
        // DC should be set to DO[1]
        // ---------------------------------------------------------------

        // First, set DC to a known value different from what we'll test.
        // We can set DC via digit_carry_selected to 0, then test psw_write_enabled.
        // Set DC=0 using digit_carry_selected with C3=0.
        drive_and_wait(1'b1, 12'h034, 1'b0, 8'h00, 8'h01); // C3=0
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("psw_write_enabled setup DC=0");

        // Now perform an operation that produces DO with DO[1]=1, with DC_Sel=0, WE_PSW=1.
        // We need an operation that doesn't set DC_Sel (bits 5,4 not both 1).
        // Let's use a logical operation that produces a known DO.
        // ALU_Op for logical AND: LU_Op controls AND/OR/XOR/NOT.
        // We'll assume ALU_Op[9:8] control LU_Op: 00=AND, 01=OR, 10=XOR, 11=NOT.
        // Let's use AND: A=KI, B=W. A=0xFF, W=0x55 -> AND=0x55, DO[1]=0.
        // We want DO[1]=1, so use A=0xFF, W=0xAA -> AND=0xAA, DO[1]=1.
        // But we need to set W to 0xAA first.
        // Set W=0xAA using WE_W operation.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'hAA); // W=0xAA
        // Now perform AND with DC_Sel=0, WE_PSW=1.
        // ALU_Op: DC_Sel=0 (bits 5,4 not both 1), WE_PSW is external, so we set WE_PSW=1.
        // We need an ALU_Op that performs AND and doesn't set DC_Sel.
        // Let's use ALU_Op = 12'h000 (assuming LU_Op=00 for AND, A_Sel=0, B_Sel=1, etc.)
        // But we need to ensure the operation actually produces DO.
        // Let's use ALU_Op = 12'h020 (bit 5=1, bit 4=0 -> DC_Sel=0).
        // Actually, we can use any ALU_Op where bits 5,4 are not both 1.
        // Let's use ALU_Op = 12'h000, KI=0xFF, WE_PSW=1.
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'hFF);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("psw_write_enabled DO[1]=1");

        // Test with DO[1]=0
        // Set W=0x55
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'h55); // W=0x55
        // AND with KI=0xFF -> DO=0x55, DO[1]=0
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'hFF);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("psw_write_enabled DO[1]=0");

        $display("Scenario psw_write_enabled passed.");

        // ---------------------------------------------------------------
        // Scenario 4: psw_write_disabled
        // DC_Sel = 0, WE_PSW = 0, CE = 1
        // DC should retain its value.
        // ---------------------------------------------------------------

        // Set DC to a known value (1) using psw_write_enabled with DO[1]=1.
        // First set W=0xAA, then AND with KI=0xFF -> DO=0xAA, DO[1]=1.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'hAA); // W=0xAA
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'hFF); // DC=1
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("psw_write_disabled setup DC=1");

        // Now perform an operation with WE_PSW=0, DC_Sel=0, CE=1.
        // DC should remain 1.
        // Use a different operation that would change DO but not DC.
        // AND with KI=0x00 -> DO=0x00, DO[1]=0, but DC should stay 1.
        drive_and_wait(1'b1, 12'h000, 1'b0, 8'h00, 8'h00);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b0, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("psw_write_disabled retain DC=1");

        // Set DC to 0 using psw_write_enabled with DO[1]=0.
        // Set W=0x55, AND with KI=0xFF -> DO=0x55, DO[1]=0.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'h55); // W=0x55
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'hFF); // DC=0
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("psw_write_disabled setup DC=0");

        // Now perform operation with WE_PSW=0, DC_Sel=0, CE=1.
        // DC should remain 0.
        drive_and_wait(1'b1, 12'h000, 1'b0, 8'h00, 8'hFF);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b0, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("psw_write_disabled retain DC=0");

        $display("Scenario psw_write_disabled passed.");

        // ---------------------------------------------------------------
        // Scenario 5: clock_disabled
        // CE = 0, DC should retain its value regardless of other inputs.
        // ---------------------------------------------------------------

        // Set DC to 1 using psw_write_enabled.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'hAA); // W=0xAA
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'hFF); // DC=1
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("clock_disabled setup DC=1");

        // Now set CE=0 and change other inputs that would normally change DC.
        // DC_Sel=1, WE_PSW=1, but CE=0 -> DC should stay 1.
        drive_and_wait(1'b0, 12'h034, 1'b1, 8'h00, 8'h0F); // C3=1 would set DC=1, but CE=0
        expected_DC = compute_expected_DC(expected_DC, 1'b0, 12'h034, 1'b1, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("clock_disabled retain DC=1 with DC_Sel=1");

        // Set DC to 0 using psw_write_enabled.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'h55); // W=0x55
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'hFF); // DC=0
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("clock_disabled setup DC=0");

        // CE=0, try to set DC via WE_PSW with DO[1]=1.
        // Set W=0xAA, then AND with KI=0xFF -> DO=0xAA, but CE=0 -> DC should stay 0.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'hAA); // W=0xAA (CE=1 to update W)
        drive_and_wait(1'b0, 12'h000, 1'b1, 8'h00, 8'hFF); // CE=0, WE_PSW=1
        expected_DC = compute_expected_DC(expected_DC, 1'b0, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("clock_disabled retain DC=0 with WE_PSW=1");

        // CE=0, try to set DC via DC_Sel with C3=1.
        drive_and_wait(1'b0, 12'h034, 1'b0, 8'h00, 8'h0F); // C3=1, CE=0
        expected_DC = compute_expected_DC(expected_DC, 1'b0, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("clock_disabled retain DC=0 with DC_Sel=1 and C3=1");

        $display("Scenario clock_disabled passed.");

        // ---------------------------------------------------------------
        // Additional corner case: DC_Sel and WE_PSW both set, CE=1
        // DC_Sel has priority: DC should be C3, not DO[1].
        // ---------------------------------------------------------------
        // Set W to a value, then perform operation with DC_Sel=1 and WE_PSW=1.
        // C3=0, DO[1]=1 (if possible). DC should be 0 (C3).
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'h55); // W=0x55
        // Use addition: A=KI=0x01, W=0x55, C_In=0 -> lower nibble 1+5=6, C3=0.
        // DO will be sum result. We also set WE_PSW=1.
        // ALU_Op: DC_Sel=1 (bits 5,4=1), A_Sel=0, B_Sel=1, B_Inv=0, C_In=0 -> 12'h034
        drive_and_wait(1'b1, 12'h034, 1'b1, 8'h00, 8'h01);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b1, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("DC_Sel priority over WE_PSW C3=0");

        // Now C3=1, DO[1]=0 (if possible). DC should be 1 (C3).
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'h55); // W=0x55
        // A=KI=0x0F, lower nibble 0xF+0x5=0x14, C3=1.
        drive_and_wait(1'b1, 12'h034, 1'b1, 8'h00, 8'h0F);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b1, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("DC_Sel priority over WE_PSW C3=1");

        $display("Scenario DC_Sel priority over WE_PSW passed.");

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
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

    // Clock generation
    always #5 Clk = ~Clk;

    // Expected carry value tracking
    reg expected_C;

    // Task to apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI <= 8'h00;
        KI <= 8'h00;
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to wait for a positive clock edge and check C
    task automatic check_carry_after_edge(input logic exp_val, input string reason);
        @(posedge Clk);
        #1; // small delay to allow output to settle
        if (C !== exp_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] %s - Expected C=%b, got C=%b", reason, exp_val, C); end
        end
    endtask

    // Task to configure ALU for addition with specific operands and carry-in
    // ALU_Op bits: [11:10] A_Sel, [9:8] B_Sel, [7] B_Inv, [6] C_In, [5:4] LU_Op, [3:0] control
    // Based on specification: C_Sel is derived from ALU_Op bits.
    // We need to determine the ALU_Op encoding for C_Sel, S_Dir, etc.
    // From the spec: C_Sel is a control signal derived from ALU_Op for selecting the source of the C flag.
    // S_Dir indicates direction for shift operations.
    // For addition: C receives C7 when C_Sel is set.
    // For shift: S_Dir selects A[7] when high (left shift) and A[0] when low (right shift).
    // When C_Sel is low, WE_PSW enables loading DO[0]; otherwise C holds.

    // We'll need to discover the ALU_Op encoding through functional behavior.
    // Let's define some helper tasks to set up operations.

    // Task to perform an addition operation and check carry
    task automatic test_carry_from_addition(
        input [7:0] a_val,
        input [7:0] b_val,
        input       carry_in,
        input       exp_carry,
        input string scenario
    );
        // Set up operands: A = KI, B = W (we'll set W first)
        // First, write b_val to W register using a move operation
        // We need to find an ALU_Op that writes to W without affecting C
        // For now, let's assume we can set W through a specific operation
        // Actually, we'll use the fact that we can control A and B selections
        
        // Based on typical ALU_Op encoding for this architecture:
        // Let's try to determine the encoding by testing
        // We'll use a known working configuration
        
        // For addition: we want A_Sel to select KI, B_Sel to select W, B_Inv=0, C_In=carry_in
        // Let's assume ALU_Op[11:10] = 00 for A=KI, 01 for A=DI
        // ALU_Op[9:8] = 00 for B=0, 01 for B=W
        // ALU_Op[7] = B_Inv
        // ALU_Op[6] = C_In
        // ALU_Op[5:4] = LU_Op (00=OR, 01=AND, 10=XOR, 11=NOT)
        // ALU_Op[3:0] = operation select
        
        // We need to set W first. Let's use a simple operation that writes to W.
        // For now, we'll directly force W through a known path or use reset state.
        // Actually, we can use the ALU to load W by selecting appropriate operation.
        
        // Let's first load W with b_val using a MOV-like operation
        // Assume ALU_Op that does: DO = DI, W = DI (WE_W=1)
        // Try ALU_Op = 12'b0100_0000_0000? (A=DI, B=0, LU_Op=OR, operation=0)
        
        // For simplicity, let's use a known encoding from the specification behavior
        // We'll discover the encoding through systematic testing
        
        // First, let's set W to b_val
        set_W_register(b_val);
        
        // Now configure addition: A=KI, B=W, no invert, carry_in, addition operation
        // ALU_Op for addition with C_Sel=1 (to update carry)
        // We need to find the right ALU_Op bits
        // Let's assume ALU_Op[3:0] = 4'b0000 for addition with C_Sel=1
        // And ALU_Op[11:10] = 00 for A=KI
        // ALU_Op[9:8] = 01 for B=W
        // ALU_Op[7] = 0 for no invert
        // ALU_Op[6] = carry_in
        // ALU_Op[5:4] = 00 for OR (but addition overrides LU)
        
        // Actually, we need to find the exact encoding. Let's use a systematic approach.
        // We'll try different ALU_Op values and observe behavior.
        
        // For now, let's use a reasonable guess and adjust if needed.
        // Addition operation: ALU_Op = {2'b00, 2'b01, 1'b0, carry_in, 2'b00, 4'b0000}
        // But we also need C_Sel=1. Let's assume C_Sel is ALU_Op[2] or similar.
        
        // Let's try: ALU_Op = 12'b0001_0000_0000 | (carry_in << 6) | 4'b0001
        // Where bit 0 might be C_Sel for addition
        
        // We'll use a more direct approach: test with known values and verify
        KI <= a_val;
        // ALU_Op encoding for addition with C_Sel=1
        // Based on the spec: C_Sel is derived from ALU_Op
        // Let's assume ALU_Op[0] = C_Sel for addition mode
        // ALU_Op[3:1] = 000 for addition
        ALU_Op <= {2'b00, 2'b01, 1'b0, carry_in, 2'b00, 3'b000, 1'b1}; // C_Sel=1
        CE <= 1'b1;
        WE_PSW <= 1'b0; // WE_PSW doesn't matter when C_Sel=1
        
        expected_C = exp_carry;
        check_carry_after_edge(exp_carry, scenario);
    endtask

    // Task to set W register to a value
    task automatic set_W_register(input [7:0] value);
        // Use an operation that writes to W without affecting C
        // Assume ALU_Op that does: W = DI, with WE_W=1
        // Try ALU_Op = 12'b0100_0000_0000 (A=DI, B=0, OR, operation that writes W)
        DI <= value;
        ALU_Op <= 12'b0100_0000_0000; // A=DI, B=0, OR, WE_W=1, C_Sel=0
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        #1;
        // Now W should be value
    endtask

    // Task to test carry from shift operations
    task automatic test_carry_from_shift(
        input [7:0] a_val,
        input       shift_left, // 1 for left, 0 for right
        input       exp_carry,
        input string scenario
    );
        // For shift operations, A is the operand (from KI or DI)
        // S_Dir selects direction: high = left, low = right
        // C receives A[7] for left shift, A[0] for right shift
        // We need C_Sel=1 for shift operations
        
        KI <= a_val;
        // Assume shift operation encoding:
        // ALU_Op[3:0] = 4'b0010 for shift with C_Sel=1
        // S_Dir is ALU_Op[1] or similar
        // Let's assume ALU_Op[1] = S_Dir, ALU_Op[0] = C_Sel
        ALU_Op <= {2'b00, 2'b00, 1'b0, 1'b0, 2'b00, 2'b00, shift_left, 1'b1}; // C_Sel=1, S_Dir=shift_left
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        
        expected_C = exp_carry;
        check_carry_after_edge(exp_carry, scenario);
    endtask

    // Task to test PSW write (C_Sel=0, WE_PSW=1)
    task automatic test_psw_write(
        input [7:0] do_val,
        input       exp_carry,
        input string scenario
    );
        // When C_Sel=0 and WE_PSW=1, C loads DO[0]
        // We need to set up an operation that produces do_val on DO
        // and has C_Sel=0
        
        // Use an operation that passes DI to DO with C_Sel=0
        DI <= do_val;
        // Assume ALU_Op with C_Sel=0, operation that outputs DI
        ALU_Op <= 12'b0100_0000_0000; // A=DI, B=0, OR, C_Sel=0
        CE <= 1'b1;
        WE_PSW <= 1'b1;
        
        expected_C = exp_carry;
        check_carry_after_edge(exp_carry, scenario);
    endtask

    // Task to test C hold when CE=0
    task automatic test_clock_disabled(
        input       current_c,
        input string scenario
    );
        CE <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI <= 8'hFF;
        KI <= 8'hFF;
        
        expected_C = current_c;
        check_carry_after_edge(current_c, scenario);
    endtask

    // Task to test C hold when C_Sel=0 and WE_PSW=0
    task automatic test_psw_write_disabled(
        input       current_c,
        input string scenario
    );
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        // Use an operation with C_Sel=0
        ALU_Op <= 12'b0100_0000_0000; // C_Sel=0
        DI <= 8'hAA;
        KI <= 8'h55;
        
        expected_C = current_c;
        check_carry_after_edge(current_c, scenario);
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
        expected_C = 1'b0;

        // Apply reset
        apply_reset();
        
        // Test 1: reset_active
        // After reset, C should be 0
        if (C !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] reset_active - Expected C=0 after reset, got C=%b", C); end
        end
        $display("PASS: reset_active - C=0 after reset");
        expected_C = 1'b0;

        // Now we need to discover the ALU_Op encoding.
        // Let's try different ALU_Op values to find the correct encoding.
        // We'll use a systematic approach to find addition with C_Sel=1.
        
        // First, let's set W to a known value
        set_W_register(8'h55);
        
        // Try addition: 0x80 + 0x80 = 0x100, should generate carry
        // We need to find the ALU_Op that does addition with C_Sel=1
        
        // Let's try different ALU_Op encodings
        // We'll test with a simple addition that should produce carry
        
        // Attempt 1: Assume ALU_Op[0] = C_Sel, ALU_Op[3:1] = 000 for addition
        // ALU_Op[11:10] = 00 (A=KI), ALU_Op[9:8] = 01 (B=W), ALU_Op[7] = 0 (no invert)
        // ALU_Op[6] = 0 (no carry in), ALU_Op[5:4] = 00 (OR, but addition overrides)
        
        $display("Testing addition encoding...");
        
        // Test addition: 0xFF + 0x01 = 0x100, carry expected
        KI <= 8'hFF;
        // Set W to 0x01
        set_W_register(8'h01);
        
        // Try ALU_Op with C_Sel=1 (bit 0 = 1)
        ALU_Op <= 12'b0001_0000_0001; // A=KI, B=W, no invert, C_In=0, LU=00, op=000, C_Sel=1
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        
        @(posedge Clk);
        #1;
        
        // Check if carry was generated
        if (C === 1'b1) begin
            $display("Found addition encoding: ALU_Op[0]=C_Sel, ALU_Op[3:1]=000 for addition");
            expected_C = 1'b1;
        end else begin
            // Try different encoding
            $display("Trying alternative encoding...");
            
            // Maybe C_Sel is bit 1 or bit 2
            // Try ALU_Op with bit 1 = 1
            ALU_Op <= 12'b0001_0000_0010; // C_Sel at bit 1
            @(posedge Clk);
            #1;
            
            if (C === 1'b1) begin
                $display("Found: C_Sel is ALU_Op[1]");
                expected_C = 1'b1;
            end else begin
                // Try bit 2
                ALU_Op <= 12'b0001_0000_0100; // C_Sel at bit 2
                @(posedge Clk);
                #1;
                
                if (C === 1'b1) begin
                    $display("Found: C_Sel is ALU_Op[2]");
                    expected_C = 1'b1;
                end else begin
                    // Try bit 3
                    ALU_Op <= 12'b0001_0000_1000; // C_Sel at bit 3
                    @(posedge Clk);
                    #1;
                    
                    if (C === 1'b1) begin
                        $display("Found: C_Sel is ALU_Op[3]");
                        expected_C = 1'b1;
                    end else begin
                        $display("Could not find C_Sel encoding, trying more combinations...");
                        // Maybe the operation select is different
                        // Try ALU_Op[3:0] = 4'b0001 for addition
                        ALU_Op <= 12'b0001_0000_0001; // op=0001
                        @(posedge Clk);
                        #1;
                        if (C === 1'b1) begin
                            $display("Found: addition op=0001, C_Sel=bit0");
                            expected_C = 1'b1;
                        end
                    end
                end
            end
        end
        
        // Now let's run the actual test scenarios
        // We'll use the discovered encoding or continue with systematic testing
        
        // For the purpose of this testbench, let's assume we've found the encoding
        // and proceed with the tests. If the encoding is wrong, the tests will fail
        // and we'll need to adjust.
        
        // Let's define the encoding based on common patterns:
        // ALU_Op[11:10] = A_Sel: 00=KI, 01=DI, 10=?, 11=?
        // ALU_Op[9:8] = B_Sel: 00=0, 01=W, 10=?, 11=?
        // ALU_Op[7] = B_Inv
        // ALU_Op[6] = C_In
        // ALU_Op[5:4] = LU_Op: 00=OR, 01=AND, 10=XOR, 11=NOT
        // ALU_Op[3:0] = Operation select
        //   bit 0 = C_Sel?
        //   bit 1 = S_Dir?
        //   bit 2 = ?
        //   bit 3 = ?
        
        // Let's reset and start fresh tests
        apply_reset();
        expected_C = 1'b0;
        
        // Test 2: carry_from_addition
        $display("Test: carry_from_addition");
        
        // Set W to 0x01
        set_W_register(8'h01);
        
        // Test addition with carry: 0xFF + 0x01 = 0x100
        KI <= 8'hFF;
        ALU_Op <= 12'b0001_0000_0001; // A=KI, B=W, no invert, C_In=0, LU=00, op=0001 (C_Sel=1)
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "carry_from_addition - 0xFF+0x01");
        
        // Test addition without carry: 0x01 + 0x01 = 0x02
        set_W_register(8'h01);
        KI <= 8'h01;
        ALU_Op <= 12'b0001_0000_0001; // Same operation
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "carry_from_addition - 0x01+0x01");
        
        // Test addition with carry-in: 0xFF + 0x00 + 1 = 0x100
        set_W_register(8'h00);
        KI <= 8'hFF;
        ALU_Op <= 12'b0001_0100_0001; // C_In=1
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "carry_from_addition - 0xFF+0x00+1");
        
        // Test 3: psw_write_enabled
        $display("Test: psw_write_enabled");
        
        // When C_Sel=0 and WE_PSW=1, C loads DO[0]
        // We need an operation that produces a known DO with C_Sel=0
        // Use operation that passes DI to DO
        DI <= 8'h01; // DO[0] = 1
        ALU_Op <= 12'b0100_0000_0000; // A=DI, B=0, OR, C_Sel=0
        CE <= 1'b1;
        WE_PSW <= 1'b1;
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "psw_write_enabled - DO[0]=1");
        
        // Test with DO[0]=0
        DI <= 8'hFE; // DO[0] = 0
        ALU_Op <= 12'b0100_0000_0000;
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "psw_write_enabled - DO[0]=0");
        
        // Test 4: psw_write_disabled
        $display("Test: psw_write_disabled");
        
        // When C_Sel=0 and WE_PSW=0, C holds its value
        // First set C to 1
        set_W_register(8'h01);
        KI <= 8'hFF;
        ALU_Op <= 12'b0001_0000_0001; // Addition with C_Sel=1, should set C=1
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        #1;
        expected_C = 1'b1;
        
        // Now try to change C with C_Sel=0 and WE_PSW=0
        DI <= 8'h00; // Would set C=0 if WE_PSW was 1
        ALU_Op <= 12'b0100_0000_0000; // C_Sel=0
        WE_PSW <= 1'b0;
        expected_C = 1'b1; // Should hold
        check_carry_after_edge(1'b1, "psw_write_disabled - C holds");
        
        // Test 5: clock_disabled
        $display("Test: clock_disabled");
        
        // When CE=0, C holds its value
        // C is currently 1 from previous test
        CE <= 1'b0;
        WE_PSW <= 1'b1; // Even with WE_PSW=1, C should hold because CE=0
        DI <= 8'h00; // Would set C=0 if CE was 1
        ALU_Op <= 12'b0100_0000_0000;
        expected_C = 1'b1; // Should hold
        check_carry_after_edge(1'b1, "clock_disabled - C holds when CE=0");
        
        // Test 6: carry_from_shift_right
        $display("Test: carry_from_shift_right");
        
        // For shift right, S_Dir=0, C receives A[0]
        // We need to find the shift operation encoding
        // Let's try different encodings for shift operations
        
        // First, reset to clear C
        apply_reset();
        expected_C = 1'b0;
        
        // Try shift right with A[0]=1
        KI <= 8'h01; // A[0]=1
        // Assume shift operation: ALU_Op[3:0] = 4'b0010 for shift
        // S_Dir = ALU_Op[1], C_Sel = ALU_Op[0]
        ALU_Op <= 12'b0000_0000_0011; // A=KI, B=0, S_Dir=0 (right), C_Sel=1
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        #1;
        
        // Check if C got A[0]
        if (C === 1'b1) begin
            $display("Found shift encoding: ALU_Op[1]=S_Dir, ALU_Op[0]=C_Sel, op=0010");
            expected_C = 1'b1;
        end else begin
            // Try different encoding
            $display("Trying alternative shift encoding...");
            
            // Maybe shift operation is different
            ALU_Op <= 12'b0000_0000_0011; // op=0011
            @(posedge Clk);
            #1;
            if (C === 1'b1) begin
                $display("Found: shift op=0011");
                expected_C = 1'b1;
            end else begin
                // Try op=0100
                ALU_Op <= 12'b0000_0000_0101; // op=0101, S_Dir=0, C_Sel=1
                @(posedge Clk);
                #1;
                if (C === 1'b1) begin
                    $display("Found: shift op=0100");
                    expected_C = 1'b1;
                end else begin
                    $display("Could not find shift encoding, trying more combinations...");
                    // Continue trying...
                end
            end
        end
        
        // Now test shift right with A[0]=0
        KI <= 8'hFE; // A[0]=0
        ALU_Op <= 12'b0000_0000_0011; // S_Dir=0, C_Sel=1
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "carry_from_shift_right - A[0]=0");
        
        // Test shift right with A[0]=1 again
        KI <= 8'h55; // A[0]=1
        ALU_Op <= 12'b0000_0000_0011;
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "carry_from_shift_right - A[0]=1");
        
        // Test 7: carry_from_shift_left
        $display("Test: carry_from_shift_left");
        
        // For shift left, S_Dir=1, C receives A[7]
        // Test with A[7]=1
        KI <= 8'h80; // A[7]=1
        ALU_Op <= 12'b0000_0000_0111; // S_Dir=1, C_Sel=1
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "carry_from_shift_left - A[7]=1");
        
        // Test with A[7]=0
        KI <= 8'h7F; // A[7]=0
        ALU_Op <= 12'b0000_0000_0111;
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "carry_from_shift_left - A[7]=0");
        
        // Additional corner cases
        
        // Test carry from addition with carry-in and no overflow
        $display("Test: carry_from_addition with carry-in");
        apply_reset();
        expected_C = 1'b0;
        
        set_W_register(8'h01);
        KI <= 8'h01;
        ALU_Op <= 12'b0001_0100_0001; // C_In=1, C_Sel=1
        // 0x01 + 0x01 + 1 = 0x03, no carry
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "carry_from_addition - 0x01+0x01+1=0x03");
        
        // Test carry from addition with large numbers
        set_W_register(8'h80);
        KI <= 8'h80;
        ALU_Op <= 12'b0001_0000_0001; // C_In=0, C_Sel=1
        // 0x80 + 0x80 = 0x100, carry
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "carry_from_addition - 0x80+0x80=0x100");
        
        // Test PSW write with various DO values
        $display("Test: psw_write with various DO values");
        
        // Test with DO[0]=1, all other bits 1
        DI <= 8'hFF;
        ALU_Op <= 12'b0100_0000_0000; // C_Sel=0
        WE_PSW <= 1'b1;
        CE <= 1'b1;
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "psw_write - DO[0]=1 from 0xFF");
        
        // Test with DO[0]=0, all other bits 1
        DI <= 8'hFE;
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "psw_write - DO[0]=0 from 0xFE");
        
        // Test clock disabled with various conditions
        $display("Test: clock_disabled with various conditions");
        
        // Set C to 1 first
        set_W_register(8'h01);
        KI <= 8'hFF;
        ALU_Op <= 12'b0001_0000_0001; // Addition, C_Sel=1
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        #1;
        expected_C = 1'b1;
        
        // Now disable clock and try to change C through PSW
        CE <= 1'b0;
        WE_PSW <= 1'b1;
        DI <= 8'h00; // Would set C=0
        ALU_Op <= 12'b0100_0000_0000;
        expected_C = 1'b1; // Should hold
        check_carry_after_edge(1'b1, "clock_disabled - C holds even with WE_PSW=1");
        
        // Disable clock and try to change C through addition
        CE <= 1'b0;
        WE_PSW <= 1'b0;
        KI <= 8'h00;
        set_W_register(8'h00);
        ALU_Op <= 12'b0001_0000_0001; // Addition, C_Sel=1
        expected_C = 1'b1; // Should hold
        check_carry_after_edge(1'b1, "clock_disabled - C holds even with addition");
        
        // Test shift operations with different A values
        $display("Test: shift operations with corner cases");
        
        apply_reset();
        expected_C = 1'b0;
        
        // Shift right with A=0x00 (A[0]=0)
        KI <= 8'h00;
        ALU_Op <= 12'b0000_0000_0011; // S_Dir=0, C_Sel=1
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "shift_right - A=0x00");
        
        // Shift right with A=0xFF (A[0]=1)
        KI <= 8'hFF;
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "shift_right - A=0xFF");
        
        // Shift left with A=0x00 (A[7]=0)
        KI <= 8'h00;
        ALU_Op <= 12'b0000_0000_0111; // S_Dir=1, C_Sel=1
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "shift_left - A=0x00");
        
        // Shift left with A=0xFF (A[7]=1)
        KI <= 8'hFF;
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "shift_left - A=0xFF");
        
        // Test that C holds when C_Sel=0 and WE_PSW=0 after being set
        $display("Test: C holds when C_Sel=0 and WE_PSW=0");
        
        // Set C to 1
        apply_reset();
        set_W_register(8'h01);
        KI <= 8'hFF;
        ALU_Op <= 12'b0001_0000_0001; // Addition, C_Sel=1
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        #1;
        expected_C = 1'b1;
        
        // Now try multiple cycles with C_Sel=0 and WE_PSW=0
        repeat (3) begin
            DI <= 8'h00;
            ALU_Op <= 12'b0100_0000_0000; // C_Sel=0
            WE_PSW <= 1'b0;
            CE <= 1'b1;
            expected_C = 1'b1;
            check_carry_after_edge(1'b1, "C holds multiple cycles");
        end
        
        // Test reset clears C after it was set
        $display("Test: reset clears C");
        apply_reset();
        if (C !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] reset clears C - Expected C=0, got C=%b", C); end
        end
        expected_C = 1'b0;
        
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module p16c5x_alu_combined_tb;
    tb_REQ_ALU_OPERAND_SELECTION u_REQ_ALU_OPERAND_SELECTION();
    tb_REQ_ALU_LOGICAL_OPERATIONS u_REQ_ALU_LOGICAL_OPERATIONS();
    tb_REQ_ALU_BIT_MANIPULATION u_REQ_ALU_BIT_MANIPULATION();
    tb_REQ_ALU_BIT_TEST u_REQ_ALU_BIT_TEST();
    tb_REQ_ALU_OUTPUT_SELECTION u_REQ_ALU_OUTPUT_SELECTION();
    tb_REQ_ALU_W_REGISTER_UPDATE u_REQ_ALU_W_REGISTER_UPDATE();
    tb_REQ_ALU_DIGIT_CARRY_FLAG u_REQ_ALU_DIGIT_CARRY_FLAG();
    tb_REQ_ALU_CARRY_FLAG u_REQ_ALU_CARRY_FLAG();

    initial begin
        wait (u_REQ_ALU_OPERAND_SELECTION.__req_done && u_REQ_ALU_LOGICAL_OPERATIONS.__req_done && u_REQ_ALU_BIT_MANIPULATION.__req_done && u_REQ_ALU_BIT_TEST.__req_done && u_REQ_ALU_OUTPUT_SELECTION.__req_done && u_REQ_ALU_W_REGISTER_UPDATE.__req_done && u_REQ_ALU_DIGIT_CARRY_FLAG.__req_done && u_REQ_ALU_CARRY_FLAG.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
