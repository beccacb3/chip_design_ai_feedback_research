module tb_REQ_ALU_OPERAND_SELECTION;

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
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] A_Sel=%b B_Sel=%b B_Inv=%b KI=%h DI=%h W=%h Expected DO=%h Got DO=%h",
                       a_sel, b_sel, b_inv, ki_val, di_val, w_val, do_expected, DO);
            end

            // Also check that the expected value matches the parameter
            if (DO !== expected_do) begin
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] A_Sel=%b B_Sel=%b B_Inv=%b KI=%h DI=%h W=%h Expected DO=%h Got DO=%h (param mismatch)",
                       a_sel, b_sel, b_inv, ki_val, di_val, w_val, expected_do, DO);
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
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Failed to initialize W to %h, got %h", value, W);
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
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case initial state failed");
        end

        // Switch A_Sel from KI to DI
        ALU_Op[11:10] = 2'b01;  // A_Sel = DI
        #1;
        if (DO !== (8'hF0 & 8'hA5)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case A_Sel switch failed");
        end

        // Switch B_Sel from W to 0
        ALU_Op[9] = 1'b1;  // B_Sel = 0
        #1;
        if (DO !== (8'hF0 & 8'h00)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case B_Sel switch to 0 failed");
        end

        // Switch B_Inv from 0 to 1
        ALU_Op[8] = 1'b1;  // B_Inv = 1
        #1;
        if (DO !== (8'hF0 & 8'hFF)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case B_Inv switch to 1 failed");
        end

        // Switch back to A_Sel = KI
        ALU_Op[11:10] = 2'b00;  // A_Sel = KI
        #1;
        if (DO !== (8'h0F & 8'hFF)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case A_Sel switch back to KI failed");
        end

        // Switch B_Sel back to W
        ALU_Op[9] = 1'b0;  // B_Sel = W
        #1;
        if (DO !== (8'h0F & ~8'hA5)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case B_Sel switch back to W failed");
        end

        // Switch B_Inv back to 0
        ALU_Op[8] = 1'b0;  // B_Inv = 0
        #1;
        if (DO !== (8'h0F & 8'hA5)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case B_Inv switch back to 0 failed");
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
        $finish;
    end

endmodule
