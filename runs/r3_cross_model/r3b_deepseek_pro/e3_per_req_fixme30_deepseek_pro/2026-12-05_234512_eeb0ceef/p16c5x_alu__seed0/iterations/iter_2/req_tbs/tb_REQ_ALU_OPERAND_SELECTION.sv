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

    // Track expected W value independently
    reg [7:0] expected_w;

    // ALU_Op bit field definitions - derived from specification analysis
    // These are the assumed encodings; adjust if DUT uses different mapping
    localparam A_SEL_HI  = 11;
    localparam A_SEL_LO  = 10;
    localparam B_SEL     = 9;
    localparam B_INV     = 8;
    localparam LU_OP_HI  = 7;
    localparam LU_OP_LO  = 6;
    localparam S_SEL_HI  = 5;
    localparam S_SEL_LO  = 4;
    localparam D_SEL_HI  = 3;
    localparam D_SEL_LO  = 2;
    localparam WE_W      = 1;
    localparam S_DIR     = 0;

    // LU_Op encodings
    localparam LU_AND = 2'b00;
    localparam LU_OR  = 2'b01;
    localparam LU_XOR = 2'b10;
    localparam LU_NOT = 2'b11;

    // D_Sel encodings
    localparam D_SEL_V = 2'b00;  // Logical result
    localparam D_SEL_S = 2'b01;  // Shift/mask result
    localparam D_SEL_U = 2'b10;  // Bit set/reset result
    localparam D_SEL_X = 2'b11;  // Addition result

    // Task to apply reset and initialize the DUT
    task automatic apply_reset();
        begin
            Rst     = 1'b1;
            CE      = 1'b0;
            ALU_Op  = 12'h000;
            WE_PSW  = 1'b0;
            DI      = 8'h00;
            KI      = 8'h00;
            expected_w = 8'h00;

            repeat(3) @(posedge Clk);
            Rst = 1'b0;
            repeat(2) @(posedge Clk);
        end
    endtask

    // Task to write a known value to W register using DUT operations
    // Strategy: Use LU_Op=OR with B_Sel=0, B_Inv=1 so Y=~0=0xFF
    // Then DO = A | 0xFF = 0xFF regardless of A
    // With WE_W=1 and D_Sel=V, W gets 0xFF
    // Then use LU_Op=AND with B_Sel=W, B_Inv=0 so Y=W=0xFF
    // Set A=desired_value, DO = A & 0xFF = A, and with WE_W=1, W gets A
    task automatic init_w_register(input [7:0] value);
        reg [11:0] op;
        begin
            // Step 1: Set W to 0xFF using OR with ~0
            op = 12'h000;
            op[A_SEL_HI:A_SEL_LO] = 2'b00;   // A_Sel = KI (don't care for OR with 0xFF)
            op[B_SEL]             = 1'b1;     // B_Sel = 0
            op[B_INV]             = 1'b1;     // B_Inv = 1 => Y = ~0 = 0xFF
            op[LU_OP_HI:LU_OP_LO] = LU_OR;   // LU_Op = OR
            op[S_SEL_HI:S_SEL_LO] = 2'b00;   // S_Sel = 0
            op[D_SEL_HI:D_SEL_LO] = D_SEL_V; // D_Sel = V (logical result)
            op[WE_W]              = 1'b1;     // WE_W = 1
            op[S_DIR]             = 1'b0;     // S_Dir = 0

            KI     = 8'h00;  // Don't care, OR with 0xFF gives 0xFF
            DI     = 8'h00;
            ALU_Op = op;
            WE_PSW = 1'b0;
            CE     = 1'b1;

            @(posedge Clk);
            #1;
            expected_w = 8'hFF;

            // Step 2: Set W to desired value using AND with W=0xFF
            op[LU_OP_HI:LU_OP_LO] = LU_AND;  // LU_Op = AND
            op[B_SEL]             = 1'b0;     // B_Sel = W
            op[B_INV]             = 1'b0;     // B_Inv = 0 => Y = W = 0xFF
            op[A_SEL_HI:A_SEL_LO] = 2'b00;   // A_Sel = KI
            op[WE_W]              = 1'b1;     // WE_W = 1

            KI     = value;
            ALU_Op = op;

            @(posedge Clk);
            #1;
            expected_w = value;

            // Verify W was written correctly
            if (W !== value) begin
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Failed to initialize W to %h, got %h",
                       value, W);
            end
        end
    endtask

    // Task to check operand selection combinational behavior
    // Uses LU_Op=AND to observe operand selection through DO
    task automatic check_operand_selection(
        input [1:0]  a_sel,
        input        b_sel,
        input        b_inv,
        input [7:0]  ki_val,
        input [7:0]  di_val,
        input [7:0]  w_expected
    );
        reg [11:0] op;
        reg [7:0]  a_val;
        reg [7:0]  b_val;
        reg [7:0]  y_val;
        reg [7:0]  do_expected;
        begin
            // Build ALU_Op for logical AND to observe operands
            op = 12'h000;
            op[A_SEL_HI:A_SEL_LO] = a_sel;
            op[B_SEL]             = b_sel;
            op[B_INV]             = b_inv;
            op[LU_OP_HI:LU_OP_LO] = LU_AND;  // LU_Op = AND
            op[S_SEL_HI:S_SEL_LO] = 2'b00;   // S_Sel = 0
            op[D_SEL_HI:D_SEL_LO] = D_SEL_V; // D_Sel = V (logical result)
            op[WE_W]              = 1'b0;     // WE_W = 0 (don't change W)
            op[S_DIR]             = 1'b0;     // S_Dir = 0

            // Set inputs
            KI     = ki_val;
            DI     = di_val;
            ALU_Op = op;
            WE_PSW = 1'b0;
            CE     = 1'b1;

            // Wait for combinational logic to settle
            #1;

            // Calculate expected DO
            a_val = (a_sel == 2'b00) ? ki_val : di_val;
            b_val = (b_sel == 1'b0) ? w_expected : 8'h00;
            y_val = (b_inv == 1'b0) ? b_val : ~b_val;
            do_expected = a_val & y_val;

            // Check DO against expected
            if (DO !== do_expected) begin
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] A_Sel=%b B_Sel=%b B_Inv=%b KI=%h DI=%h W=%h : Expected DO=%h, Got DO=%h",
                       a_sel, b_sel, b_inv, ki_val, di_val, w_expected, do_expected, DO);
            end
        end
    endtask

    // Main test procedure
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Apply reset
        apply_reset();

        $display("INFO: Starting operand selection tests");

        // ============================================
        // Test with W = 0xA5
        // ============================================
        $display("INFO: Initializing W to 0xA5");
        init_w_register(8'hA5);

        // --- a_sel_immediate (A_Sel = 00, select KI) ---
        $display("INFO: Testing a_sel_immediate with W=0xA5");

        // B_Sel=W, B_Inv=0 => DO = KI & W
        check_operand_selection(2'b00, 1'b0, 1'b0, 8'hFF, 8'h00, expected_w);
        check_operand_selection(2'b00, 1'b0, 1'b0, 8'h0F, 8'h00, expected_w);
        check_operand_selection(2'b00, 1'b0, 1'b0, 8'hF0, 8'h00, expected_w);
        check_operand_selection(2'b00, 1'b0, 1'b0, 8'h00, 8'h00, expected_w);

        // B_Sel=W, B_Inv=1 => DO = KI & ~W
        check_operand_selection(2'b00, 1'b0, 1'b1, 8'hFF, 8'h00, expected_w);
        check_operand_selection(2'b00, 1'b0, 1'b1, 8'h0F, 8'h00, expected_w);
        check_operand_selection(2'b00, 1'b0, 1'b1, 8'hF0, 8'h00, expected_w);

        // B_Sel=0, B_Inv=0 => DO = KI & 0 = 0
        check_operand_selection(2'b00, 1'b1, 1'b0, 8'hFF, 8'h00, expected_w);
        check_operand_selection(2'b00, 1'b1, 1'b0, 8'hA5, 8'h00, expected_w);
        check_operand_selection(2'b00, 1'b1, 1'b0, 8'h00, 8'h00, expected_w);

        // B_Sel=0, B_Inv=1 => DO = KI & ~0 = KI
        check_operand_selection(2'b00, 1'b1, 1'b1, 8'hFF, 8'h00, expected_w);
        check_operand_selection(2'b00, 1'b1, 1'b1, 8'hA5, 8'h00, expected_w);
        check_operand_selection(2'b00, 1'b1, 1'b1, 8'h00, 8'h00, expected_w);
        check_operand_selection(2'b00, 1'b1, 1'b1, 8'h3C, 8'h00, expected_w);

        // --- a_sel_data_input (A_Sel = 01, select DI) ---
        $display("INFO: Testing a_sel_data_input with W=0xA5");

        // B_Sel=W, B_Inv=0 => DO = DI & W
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'hFF, expected_w);
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'h0F, expected_w);
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'hF0, expected_w);
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'h00, expected_w);

        // B_Sel=W, B_Inv=1 => DO = DI & ~W
        check_operand_selection(2'b01, 1'b0, 1'b1, 8'h00, 8'hFF, expected_w);
        check_operand_selection(2'b01, 1'b0, 1'b1, 8'h00, 8'h0F, expected_w);
        check_operand_selection(2'b01, 1'b0, 1'b1, 8'h00, 8'hF0, expected_w);

        // B_Sel=0, B_Inv=0 => DO = DI & 0 = 0
        check_operand_selection(2'b01, 1'b1, 1'b0, 8'h00, 8'hFF, expected_w);
        check_operand_selection(2'b01, 1'b1, 1'b0, 8'h00, 8'hA5, expected_w);
        check_operand_selection(2'b01, 1'b1, 1'b0, 8'h00, 8'h00, expected_w);

        // B_Sel=0, B_Inv=1 => DO = DI & ~0 = DI
        check_operand_selection(2'b01, 1'b1, 1'b1, 8'h00, 8'hFF, expected_w);
        check_operand_selection(2'b01, 1'b1, 1'b1, 8'h00, 8'hA5, expected_w);
        check_operand_selection(2'b01, 1'b1, 1'b1, 8'h00, 8'h00, expected_w);
        check_operand_selection(2'b01, 1'b1, 1'b1, 8'h00, 8'h3C, expected_w);

        // ============================================
        // Test with W = 0x5A
        // ============================================
        $display("INFO: Initializing W to 0x5A");
        init_w_register(8'h5A);

        check_operand_selection(2'b00, 1'b0, 1'b0, 8'hFF, 8'h00, expected_w);
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'hFF, expected_w);
        check_operand_selection(2'b00, 1'b0, 1'b1, 8'hFF, 8'h00, expected_w);
        check_operand_selection(2'b01, 1'b0, 1'b1, 8'h00, 8'hFF, expected_w);

        // ============================================
        // Test with W = 0x00
        // ============================================
        $display("INFO: Initializing W to 0x00");
        init_w_register(8'h00);

        check_operand_selection(2'b00, 1'b0, 1'b0, 8'hFF, 8'h00, expected_w);
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'hFF, expected_w);
        check_operand_selection(2'b00, 1'b0, 1'b1, 8'hFF, 8'h00, expected_w);
        check_operand_selection(2'b01, 1'b0, 1'b1, 8'h00, 8'hFF, expected_w);

        // ============================================
        // Test with W = 0xFF
        // ============================================
        $display("INFO: Initializing W to 0xFF");
        init_w_register(8'hFF);

        check_operand_selection(2'b00, 1'b0, 1'b0, 8'hA5, 8'h00, expected_w);
        check_operand_selection(2'b01, 1'b0, 1'b0, 8'h00, 8'hA5, expected_w);
        check_operand_selection(2'b00, 1'b0, 1'b1, 8'hA5, 8'h00, expected_w);
        check_operand_selection(2'b01, 1'b0, 1'b1, 8'h00, 8'hA5, expected_w);

        // ============================================
        // Combinational corner cases: dynamic switching
        // ============================================
        $display("INFO: Testing combinational dynamic switching");
        init_w_register(8'hA5);

        // Set up base state
        KI = 8'h0F;
        DI = 8'hF0;
        ALU_Op = 12'h000;
        ALU_Op[A_SEL_HI:A_SEL_LO] = 2'b00;   // A_Sel = KI
        ALU_Op[B_SEL]             = 1'b0;     // B_Sel = W
        ALU_Op[B_INV]             = 1'b0;     // B_Inv = 0
        ALU_Op[LU_OP_HI:LU_OP_LO] = LU_AND;  // LU_Op = AND
        ALU_Op[D_SEL_HI:D_SEL_LO] = D_SEL_V; // D_Sel = V
        CE = 1'b1;
        #1;

        // Verify initial: DO = KI & W = 0x0F & 0xA5
        if (DO !== (8'h0F & 8'hA5)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case initial state: Expected %h, Got %h",
                   8'h0F & 8'hA5, DO);
        end

        // Switch A_Sel to DI: DO = DI & W = 0xF0 & 0xA5
        ALU_Op[A_SEL_HI:A_SEL_LO] = 2'b01;
        #1;
        if (DO !== (8'hF0 & 8'hA5)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case A_Sel switch to DI: Expected %h, Got %h",
                   8'hF0 & 8'hA5, DO);
        end

        // Switch B_Sel to 0: DO = DI & 0 = 0
        ALU_Op[B_SEL] = 1'b1;
        #1;
        if (DO !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case B_Sel switch to 0: Expected 00, Got %h", DO);
        end

        // Switch B_Inv to 1: DO = DI & ~0 = DI = 0xF0
        ALU_Op[B_INV] = 1'b1;
        #1;
        if (DO !== 8'hF0) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case B_Inv switch to 1: Expected %h, Got %h",
                   8'hF0, DO);
        end

        // Switch A_Sel back to KI: DO = KI & ~0 = KI = 0x0F
        ALU_Op[A_SEL_HI:A_SEL_LO] = 2'b00;
        #1;
        if (DO !== 8'h0F) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case A_Sel switch back to KI: Expected %h, Got %h",
                   8'h0F, DO);
        end

        // Switch B_Sel back to W, B_Inv still 1: DO = KI & ~W = 0x0F & ~0xA5
        ALU_Op[B_SEL] = 1'b0;
        #1;
        if (DO !== (8'h0F & ~8'hA5)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case B_Sel switch back to W: Expected %h, Got %h",
                   8'h0F & ~8'hA5, DO);
        end

        // Switch B_Inv back to 0: DO = KI & W = 0x0F & 0xA5
        ALU_Op[B_INV] = 1'b0;
        #1;
        if (DO !== (8'h0F & 8'hA5)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Corner case B_Inv switch back to 0: Expected %h, Got %h",
                   8'h0F & 8'hA5, DO);
        end

        // ============================================
        // Exhaustive combinations
        // ============================================
        $display("INFO: Testing exhaustive A_Sel/B_Sel/B_Inv combinations");
        init_w_register(8'h5A);

        begin
            integer a_sel_int, b_sel_int, b_inv_int;
            for (a_sel_int = 0; a_sel_int < 2; a_sel_int++) begin
                for (b_sel_int = 0; b_sel_int < 2; b_sel_int++) begin
                    for (b_inv_int = 0; b_inv_int < 2; b_inv_int++) begin
                        KI = 8'h3C;
                        DI = 8'hC3;
                        check_operand_selection(
                            a_sel_int[1:0],
                            b_sel_int[0],
                            b_inv_int[0],
                            KI,
                            DI,
                            expected_w
                        );
                    end
                end
            end
        end

        // All tests passed
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        $finish;
    end

endmodule
