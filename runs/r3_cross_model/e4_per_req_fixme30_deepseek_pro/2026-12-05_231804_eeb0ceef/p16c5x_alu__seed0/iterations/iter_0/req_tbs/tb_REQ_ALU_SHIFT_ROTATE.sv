module tb_REQ_ALU_SHIFT_ROTATE;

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

    // Task to run one ALU cycle with given parameters
    // We drive inputs on negedge, then check outputs after posedge
    task automatic run_cycle(
        input [11:0] op,
        input        we_psw_val,
        input [7:0]  di_val,
        input [7:0]  ki_val,
        input        ce_val
    );
        @(negedge Clk);
        ALU_Op <= op;
        WE_PSW <= we_psw_val;
        DI     <= di_val;
        KI     <= ki_val;
        CE     <= ce_val;
        @(posedge Clk);
        // Allow combinational outputs to settle
        #1;
    endtask

    // Task to check DO output
    task automatic check_DO(
        input [7:0] expected,
        input [7:0] actual,
        input string context
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DO expected 0x%02h, got 0x%02h",
                   context, expected, actual);
        end
    endtask

    // Task to check W output
    task automatic check_W(
        input [7:0] expected,
        input [7:0] actual,
        input string context
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: W expected 0x%02h, got 0x%02h",
                   context, expected, actual);
        end
    endtask

    // Task to check Z_Tst
    task automatic check_Z_Tst(
        input        expected,
        input        actual,
        input string context
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Z_Tst expected %b, got %b",
                   context, expected, actual);
        end
    endtask

    // Task to check g output
    task automatic check_g(
        input        expected,
        input        actual,
        input string context
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: g expected %b, got %b",
                   context, expected, actual);
        end
    endtask

    // Task to check Z flag
    task automatic check_Z(
        input        expected,
        input        actual,
        input string context
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Z expected %b, got %b",
                   context, expected, actual);
        end
    endtask

    // Task to check DC flag
    task automatic check_DC(
        input        expected,
        input        actual,
        input string context
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DC expected %b, got %b",
                   context, expected, actual);
        end
    endtask

    // Task to check C flag
    task automatic check_C(
        input        expected,
        input        actual,
        input string context
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: C expected %b, got %b",
                   context, expected, actual);
        end
    endtask

    // ============================================================
    // Test procedures
    // ============================================================

    // According to the specification:
    // S_Sel = ALU_Op[1:0]
    // 00: pass B (B is W register or zero, depending on B_Sel)
    //     B_Sel is ALU_Op[3]? Need to infer from spec.
    //     From spec: "B is either the W register or zero"
    //     We'll test both cases by setting appropriate ALU_Op bits.
    //     For pass B, S = B.
    // 01: swap nibbles of A (A is KI or DI based on A_Sel)
    //     A_Sel is ALU_Op[2]? Spec: "A is selected between KI and DI"
    //     We'll test both.
    // 10: shift right with carry
    // 11: shift left with carry

    // We need to determine the exact ALU_Op bit fields.
    // From the spec:
    // - S_Sel = ALU_Op[1:0]
    // - A_Sel = ALU_Op[2] (0: KI, 1: DI) - inferred
    // - B_Sel = ALU_Op[3] (0: zero, 1: W) - inferred
    // - B_Inv = ALU_Op[4] - inferred
    // - C_In  = ALU_Op[5] - inferred
    // - WE_W  = ALU_Op[6] - inferred
    // - D_Sel = ALU_Op[8:7] - inferred
    // - S_Dir = ALU_Op[9] - inferred for shift direction? Actually S_Sel already defines shift direction.
    //   But spec says S_Dir indicates direction for shift operations.
    //   Let's assume S_Dir = ALU_Op[9] for shift right/left carry source.
    // - C_Drv = ALU_Op[10] - inferred
    // - Z_Sel, DC_Sel, C_Sel = ALU_Op[11:?] - inferred

    // For our tests, we'll set ALU_Op to control S_Sel and observe S behavior.
    // S is an internal signal, but it drives DO based on D_Sel.
    // D_Sel = ALU_Op[8:7]: 00 = V, 01 = S, 10 = U, 11 = X (inferred)
    // So to observe S on DO, we set D_Sel = 01.

    // Let's define constants for ALU_Op fields
    localparam [1:0] S_SEL_PASS_B    = 2'b00;
    localparam [1:0] S_SEL_SWAP_NIB  = 2'b01;
    localparam [1:0] S_SEL_SHIFT_R   = 2'b10;
    localparam [1:0] S_SEL_SHIFT_L   = 2'b11;

    localparam [1:0] D_SEL_V = 2'b00;
    localparam [1:0] D_SEL_S = 2'b01;
    localparam [1:0] D_SEL_U = 2'b10;
    localparam [1:0] D_SEL_X = 2'b11;

    // A_Sel: 0 = KI, 1 = DI
    localparam A_SEL_KI = 1'b0;
    localparam A_SEL_DI = 1'b1;

    // B_Sel: 0 = zero, 1 = W
    localparam B_SEL_ZERO = 1'b0;
    localparam B_SEL_W    = 1'b1;

    // Function to build ALU_Op
    function automatic [11:0] build_op(
        input [1:0] s_sel,
        input       a_sel,
        input       b_sel,
        input       b_inv,
        input       c_in,
        input       we_w,
        input [1:0] d_sel,
        input       s_dir,
        input       c_drv,
        input [1:0] flag_sel  // Z_Sel, DC_Sel, C_Sel - simplified
    );
        // ALU_Op[1:0]   = s_sel
        // ALU_Op[2]     = a_sel
        // ALU_Op[3]     = b_sel
        // ALU_Op[4]     = b_inv
        // ALU_Op[5]     = c_in
        // ALU_Op[6]     = we_w
        // ALU_Op[8:7]   = d_sel
        // ALU_Op[9]     = s_dir
        // ALU_Op[10]    = c_drv
        // ALU_Op[11]    = flag_sel[0] (Z_Sel)
        // Actually we need more bits for DC_Sel and C_Sel.
        // Let's assume ALU_Op[11] is Z_Sel, and other flags are controlled by WE_PSW.
        // For simplicity, we'll set unused bits to 0.
        build_op = {flag_sel[0], c_drv, s_dir, d_sel, we_w, c_in, b_inv, b_sel, a_sel, s_sel};
    endfunction

    // ============================================================
    // Main test sequence
    // ============================================================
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
        apply_reset();

        // --------------------------------------------------------
        // Test 1: pass_b (S_Sel = 00)
        // S = B, where B is W (if B_Sel=1) or zero (if B_Sel=0)
        // We'll test both cases.
        // --------------------------------------------------------
        $display("Test 1: pass_b");

        // First, set W to a known value by performing an operation that writes W.
        // We'll use an addition that writes to W (WE_W=1, D_Sel=X, etc.)
        // But simpler: we can use pass_b with WE_W=1 to write to W?
        // Actually, W is updated from S? Or from DO? Spec says W is updated based on operation.
        // Let's use a known operation to set W.
        // We'll set W by doing: S_Sel=pass_b, B_Sel=W (but W is initially unknown).
        // Better: use reset to set W to 0? Spec doesn't say reset initializes W.
        // We'll assume W is unknown after reset. We need to initialize it.
        // Let's use an operation that writes a known value to W.
        // For example, addition: A + Y -> X, and if D_Sel=X and WE_W=1, W gets X.
        // Let's set A=KI=0x55, Y=B=0 (B_Sel=0, B_Inv=0), C_In=0.
        // Then X = 0x55 + 0 + 0 = 0x55. W gets 0x55.
        // ALU_Op: S_Sel=don't care, A_Sel=KI, B_Sel=0, B_Inv=0, C_In=0, WE_W=1, D_Sel=X(11)
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b1, D_SEL_X, 1'b0, 1'b0, 2'b00),
            1'b0,  // WE_PSW
            8'h00, // DI
            8'h55, // KI
            1'b1   // CE
        );
        // Check W = 0x55
        check_W(8'h55, W, "Init W to 0x55");

        // Now test pass_b with B_Sel=W (B = W = 0x55)
        // D_Sel=S to observe S on DO
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_W, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h00,
            1'b1
        );
        check_DO(8'h55, DO, "pass_b: B=W=0x55");

        // Test pass_b with B_Sel=0 (B = 0)
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h00,
            1'b1
        );
        check_DO(8'h00, DO, "pass_b: B=0");

        // Test pass_b with B_Inv=1 (Y = ~B)
        // B = W = 0x55, Y = ~0x55 = 0xAA
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_W, 1'b1, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h00,
            1'b1
        );
        check_DO(8'hAA, DO, "pass_b: B=W=0x55, B_Inv=1 -> 0xAA");

        // --------------------------------------------------------
        // Test 2: swap_nibbles (S_Sel = 01)
        // S = {A[3:0], A[7:4]}
        // A is KI (A_Sel=0) or DI (A_Sel=1)
        // --------------------------------------------------------
        $display("Test 2: swap_nibbles");

        // Test with A=KI=0x3C -> swapped = 0xC3
        run_cycle(
            build_op(S_SEL_SWAP_NIB, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h3C,
            1'b1
        );
        check_DO(8'hC3, DO, "swap_nibbles: KI=0x3C -> 0xC3");

        // Test with A=DI=0x81 -> swapped = 0x18
        run_cycle(
            build_op(S_SEL_SWAP_NIB, A_SEL_DI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h81,
            8'h00,
            1'b1
        );
        check_DO(8'h18, DO, "swap_nibbles: DI=0x81 -> 0x18");

        // Test with A=KI=0x00 -> swapped = 0x00
        run_cycle(
            build_op(S_SEL_SWAP_NIB, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h00,
            1'b1
        );
        check_DO(8'h00, DO, "swap_nibbles: KI=0x00 -> 0x00");

        // Test with A=KI=0xFF -> swapped = 0xFF
        run_cycle(
            build_op(S_SEL_SWAP_NIB, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hFF,
            1'b1
        );
        check_DO(8'hFF, DO, "swap_nibbles: KI=0xFF -> 0xFF");

        // --------------------------------------------------------
        // Test 3: shift_right with carry (S_Sel = 10)
        // S = {C_in, A[7:1]}  (shift right, carry in becomes MSB)
        // A is KI or DI based on A_Sel
        // C_in is ALU_Op[5]
        // --------------------------------------------------------
        $display("Test 3: shift_right with carry");

        // Test: A=KI=0xAA (10101010), C_in=0 -> S = 0_1010101 = 0x55
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hAA,
            1'b1
        );
        check_DO(8'h55, DO, "shift_right: KI=0xAA, C_in=0 -> 0x55");

        // Test: A=KI=0xAA, C_in=1 -> S = 1_1010101 = 0xD5
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hAA,
            1'b1
        );
        check_DO(8'hD5, DO, "shift_right: KI=0xAA, C_in=1 -> 0xD5");

        // Test: A=DI=0x55 (01010101), C_in=0 -> S = 0_0101010 = 0x2A
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_DI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h55,
            8'h00,
            1'b1
        );
        check_DO(8'h2A, DO, "shift_right: DI=0x55, C_in=0 -> 0x2A");

        // Test: A=DI=0x55, C_in=1 -> S = 1_0101010 = 0xAA
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_DI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h55,
            8'h00,
            1'b1
        );
        check_DO(8'hAA, DO, "shift_right: DI=0x55, C_in=1 -> 0xAA");

        // Test: A=KI=0x01, C_in=0 -> S = 0_0000000 = 0x00
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h01,
            1'b1
        );
        check_DO(8'h00, DO, "shift_right: KI=0x01, C_in=0 -> 0x00");

        // Test: A=KI=0x01, C_in=1 -> S = 1_0000000 = 0x80
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h01,
            1'b1
        );
        check_DO(8'h80, DO, "shift_right: KI=0x01, C_in=1 -> 0x80");

        // Test: A=KI=0x80, C_in=0 -> S = 0_1000000 = 0x40
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h80,
            1'b1
        );
        check_DO(8'h40, DO, "shift_right: KI=0x80, C_in=0 -> 0x40");

        // Test: A=KI=0x80, C_in=1 -> S = 1_1000000 = 0xC0
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h80,
            1'b1
        );
        check_DO(8'hC0, DO, "shift_right: KI=0x80, C_in=1 -> 0xC0");

        // --------------------------------------------------------
        // Test 4: shift_left with carry (S_Sel = 11)
        // S = {A[6:0], C_in}  (shift left, carry in becomes LSB)
        // A is KI or DI based on A_Sel
        // C_in is ALU_Op[5]
        // --------------------------------------------------------
        $display("Test 4: shift_left with carry");

        // Test: A=KI=0xAA (10101010), C_in=0 -> S = 0101010_0 = 0x54
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hAA,
            1'b1
        );
        check_DO(8'h54, DO, "shift_left: KI=0xAA, C_in=0 -> 0x54");

        // Test: A=KI=0xAA, C_in=1 -> S = 0101010_1 = 0x55
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hAA,
            1'b1
        );
        check_DO(8'h55, DO, "shift_left: KI=0xAA, C_in=1 -> 0x55");

        // Test: A=DI=0x55 (01010101), C_in=0 -> S = 1010101_0 = 0xAA
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_DI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h55,
            8'h00,
            1'b1
        );
        check_DO(8'hAA, DO, "shift_left: DI=0x55, C_in=0 -> 0xAA");

        // Test: A=DI=0x55, C_in=1 -> S = 1010101_1 = 0xAB
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_DI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h55,
            8'h00,
            1'b1
        );
        check_DO(8'hAB, DO, "shift_left: DI=0x55, C_in=1 -> 0xAB");

        // Test: A=KI=0x80 (10000000), C_in=0 -> S = 0000000_0 = 0x00
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h80,
            1'b1
        );
        check_DO(8'h00, DO, "shift_left: KI=0x80, C_in=0 -> 0x00");

        // Test: A=KI=0x80, C_in=1 -> S = 0000000_1 = 0x01
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h80,
            1'b1
        );
        check_DO(8'h01, DO, "shift_left: KI=0x80, C_in=1 -> 0x01");

        // Test: A=KI=0x01 (00000001), C_in=0 -> S = 0000001_0 = 0x02
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h01,
            1'b1
        );
        check_DO(8'h02, DO, "shift_left: KI=0x01, C_in=0 -> 0x02");

        // Test: A=KI=0x01, C_in=1 -> S = 0000001_1 = 0x03
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h01,
            1'b1
        );
        check_DO(8'h03, DO, "shift_left: KI=0x01, C_in=1 -> 0x03");

        // --------------------------------------------------------
        // Test Z_Tst for shift operations
        // Z_Tst should be 1 when DO is zero
        // --------------------------------------------------------
        $display("Test Z_Tst for shift operations");

        // shift_right: A=KI=0x01, C_in=0 -> DO=0x00, Z_Tst should be 1
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h01,
            1'b1
        );
        check_Z_Tst(1'b1, Z_Tst, "Z_Tst: shift_right result 0x00");

        // shift_left: A=KI=0x80, C_in=0 -> DO=0x00, Z_Tst should be 1
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h80,
            1'b1
        );
        check_Z_Tst(1'b1, Z_Tst, "Z_Tst: shift_left result 0x00");

        // shift_right: A=KI=0xAA, C_in=0 -> DO=0x55, Z_Tst should be 0
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hAA,
            1'b1
        );
        check_Z_Tst(1'b0, Z_Tst, "Z_Tst: shift_right result 0x55");

        // --------------------------------------------------------
        // Test CE gating
        // When CE=0, DO and W should not update
        // --------------------------------------------------------
        $display("Test CE gating");

        // Set W to a known value first
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b1, D_SEL_X, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hAA,
            1'b1
        );
        check_W(8'hAA, W, "Set W to 0xAA");

        // Now try to change W with CE=0
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b1, D_SEL_X, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h55,
            1'b0  // CE=0
        );
        // W should remain 0xAA
        check_W(8'hAA, W, "CE=0: W should not change");

        // DO should also not change with CE=0
        // First set DO to a known value
        run_cycle(
            build_op(S_SEL_SWAP_NIB, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h3C,
            1'b1
        );
        check_DO(8'hC3, DO, "Set DO to 0xC3");

        // Now try to change DO with CE=0
        run_cycle(
            build_op(S_SEL_SWAP_NIB, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h81,
            1'b0  // CE=0
        );
        // DO should remain 0xC3
        check_DO(8'hC3, DO, "CE=0: DO should not change");

        // --------------------------------------------------------
        // Test WE_W functionality
        // When WE_W=0, W should not update even if operation would normally write W
        // --------------------------------------------------------
        $display("Test WE_W gating");

        // Set W to known value
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b1, D_SEL_X, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hCC,
            1'b1
        );
        check_W(8'hCC, W, "Set W to 0xCC");

        // Now try operation with WE_W=0
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_X, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hDD,
            1'b1
        );
        // W should remain 0xCC
        check_W(8'hCC, W, "WE_W=0: W should not change");

        // --------------------------------------------------------
        // Test flag updates with WE_PSW
        // Z flag should update when WE_PSW=1 and Z_Sel selects appropriate source
        // For S operations, Z should reflect DO==0
        // --------------------------------------------------------
        $display("Test flag updates with WE_PSW");

        // First, set Z to a known state (1) by performing an operation that results in zero
        // and has WE_PSW=1 and Z_Sel=1 (assuming Z_Sel=1 means update from DO)
        // We'll use shift_right to get DO=0x00
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,  // WE_PSW=1
            8'h00,
            8'h01,
            1'b1
        );
        check_Z(1'b1, Z, "Z flag should be 1 when DO=0x00 and WE_PSW=1");

        // Now perform operation with non-zero result, WE_PSW=1
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'hAA,
            1'b1
        );
        check_Z(1'b0, Z, "Z flag should be 0 when DO=0x55 and WE_PSW=1");

        // Test that Z does not update when WE_PSW=0
        // First set Z to 1
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'h01,
            1'b1
        );
        check_Z(1'b1, Z, "Set Z to 1");

        // Now perform operation with non-zero result but WE_PSW=0
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b0,  // WE_PSW=0
            8'h00,
            8'hAA,
            1'b1
        );
        // Z should remain 1
        check_Z(1'b1, Z, "Z should remain 1 when WE_PSW=0");

        // --------------------------------------------------------
        // Test carry flag behavior for shift operations
        // For shift right: C flag should get A[0] (the bit shifted out)
        // For shift left:  C flag should get A[7] (the bit shifted out)
        // This depends on C_Drv and C_Sel settings.
        // We'll test with WE_PSW=1 and appropriate C_Sel.
        // --------------------------------------------------------
        $display("Test carry flag for shift operations");

        // Shift right: A=KI=0xAA (10101010), A[0]=0 -> C should be 0
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'hAA,
            1'b1
        );
        check_C(1'b0, C, "Shift right: A=0xAA, A[0]=0 -> C=0");

        // Shift right: A=KI=0x55 (01010101), A[0]=1 -> C should be 1
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'h55,
            1'b1
        );
        check_C(1'b1, C, "Shift right: A=0x55, A[0]=1 -> C=1");

        // Shift left: A=KI=0xAA (10101010), A[7]=1 -> C should be 1
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'hAA,
            1'b1
        );
        check_C(1'b1, C, "Shift left: A=0xAA, A[7]=1 -> C=1");

        // Shift left: A=KI=0x55 (01010101), A[7]=0 -> C should be 0
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'h55,
            1'b1
        );
        check_C(1'b0, C, "Shift left: A=0x55, A[7]=0 -> C=0");

        // --------------------------------------------------------
        // Test DC flag for shift operations
        // DC is typically digit carry from addition. For shift operations,
        // it may be driven by something else or remain unchanged.
        // We'll just verify it doesn't cause issues.
        // --------------------------------------------------------
        $display("Test DC flag for shift operations (no specific check, just ensure no X)");

        // Perform a shift operation and check DC is not X
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'hAA,
            1'b1
        );
        if ($isunknown(DC)) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] DC is X after shift operation");
        end

        // --------------------------------------------------------
        // Test g output for bit test operations
        // g is related to bit testing (T signal). For shift operations,
        // it may not be directly relevant, but we should ensure it's not X.
        // --------------------------------------------------------
        $display("Test g output (ensure not X)");
        if ($isunknown(g)) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] g is X after shift operation");
        end

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("PASS: [REQ_ALU_SHIFT_ROTATE]");
        $finish;
    end

endmodule
