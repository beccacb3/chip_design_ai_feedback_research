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
    task automatic apply_reset;
        begin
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
        end
    endtask

    // Task to run one ALU cycle with given parameters
    task automatic run_cycle;
        input [11:0] op;
        input        we_psw_val;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        input        ce_val;
        begin
            @(negedge Clk);
            ALU_Op <= op;
            WE_PSW <= we_psw_val;
            DI     <= di_val;
            KI     <= ki_val;
            CE     <= ce_val;
            @(posedge Clk);
            #1;
        end
    endtask

    // Check tasks using traditional non-ANSI port style for Icarus compatibility
    task automatic check_DO;
        input [7:0] expected;
        input [7:0] actual;
        input [1023:0] context;
        begin
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DO expected 0x%02h, got 0x%02h",
                       context, expected, actual);
            end
        end
    endtask

    task automatic check_W;
        input [7:0] expected;
        input [7:0] actual;
        input [1023:0] context;
        begin
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: W expected 0x%02h, got 0x%02h",
                       context, expected, actual);
            end
        end
    endtask

    task automatic check_Z_Tst;
        input        expected;
        input        actual;
        input [1023:0] context;
        begin
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Z_Tst expected %b, got %b",
                       context, expected, actual);
            end
        end
    endtask

    task automatic check_g;
        input        expected;
        input        actual;
        input [1023:0] context;
        begin
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: g expected %b, got %b",
                       context, expected, actual);
            end
        end
    endtask

    task automatic check_Z;
        input        expected;
        input        actual;
        input [1023:0] context;
        begin
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Z expected %b, got %b",
                       context, expected, actual);
            end
        end
    endtask

    task automatic check_DC;
        input        expected;
        input        actual;
        input [1023:0] context;
        begin
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DC expected %b, got %b",
                       context, expected, actual);
            end
        end
    endtask

    task automatic check_C;
        input        expected;
        input        actual;
        input [1023:0] context;
        begin
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: C expected %b, got %b",
                       context, expected, actual);
            end
        end
    endtask

    // Localparam definitions for ALU_Op fields
    localparam [1:0] S_SEL_PASS_B    = 2'b00;
    localparam [1:0] S_SEL_SWAP_NIB  = 2'b01;
    localparam [1:0] S_SEL_SHIFT_R   = 2'b10;
    localparam [1:0] S_SEL_SHIFT_L   = 2'b11;

    localparam [1:0] D_SEL_V = 2'b00;
    localparam [1:0] D_SEL_S = 2'b01;
    localparam [1:0] D_SEL_U = 2'b10;
    localparam [1:0] D_SEL_X = 2'b11;

    localparam A_SEL_KI = 1'b0;
    localparam A_SEL_DI = 1'b1;

    localparam B_SEL_ZERO = 1'b0;
    localparam B_SEL_W    = 1'b1;

    // Function to build ALU_Op
    function automatic [11:0] build_op;
        input [1:0] s_sel;
        input       a_sel;
        input       b_sel;
        input       b_inv;
        input       c_in;
        input       we_w;
        input [1:0] d_sel;
        input       s_dir;
        input       c_drv;
        input [1:0] flag_sel;
        reg [11:0] result;
        begin
            result = {flag_sel[0], c_drv, s_dir, d_sel, we_w, c_in, b_inv, b_sel, a_sel, s_sel};
            build_op = result;
        end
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
        // --------------------------------------------------------
        $display("Test 1: pass_b");

        // Initialize W to 0x55 using addition: A=KI=0x55, B=0, C_In=0 -> X=0x55
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b1, D_SEL_X, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h55,
            1'b1
        );
        check_W(8'h55, W, "Init W to 0x55");

        // pass_b with B_Sel=W (B = W = 0x55), D_Sel=S
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_W, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h00,
            1'b1
        );
        check_DO(8'h55, DO, "pass_b: B=W=0x55");

        // pass_b with B_Sel=0 (B = 0)
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h00,
            1'b1
        );
        check_DO(8'h00, DO, "pass_b: B=0");

        // pass_b with B_Inv=1 (Y = ~B), B=W=0x55 -> Y=0xAA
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
        // --------------------------------------------------------
        $display("Test 2: swap_nibbles");

        // A=KI=0x3C -> swapped = 0xC3
        run_cycle(
            build_op(S_SEL_SWAP_NIB, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h3C,
            1'b1
        );
        check_DO(8'hC3, DO, "swap_nibbles: KI=0x3C -> 0xC3");

        // A=DI=0x81 -> swapped = 0x18
        run_cycle(
            build_op(S_SEL_SWAP_NIB, A_SEL_DI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h81,
            8'h00,
            1'b1
        );
        check_DO(8'h18, DO, "swap_nibbles: DI=0x81 -> 0x18");

        // A=KI=0x00 -> swapped = 0x00
        run_cycle(
            build_op(S_SEL_SWAP_NIB, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h00,
            1'b1
        );
        check_DO(8'h00, DO, "swap_nibbles: KI=0x00 -> 0x00");

        // A=KI=0xFF -> swapped = 0xFF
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
        // --------------------------------------------------------
        $display("Test 3: shift_right with carry");

        // A=KI=0xAA (10101010), C_in=0 -> S = 0_1010101 = 0x55
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hAA,
            1'b1
        );
        check_DO(8'h55, DO, "shift_right: KI=0xAA, C_in=0 -> 0x55");

        // A=KI=0xAA, C_in=1 -> S = 1_1010101 = 0xD5
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hAA,
            1'b1
        );
        check_DO(8'hD5, DO, "shift_right: KI=0xAA, C_in=1 -> 0xD5");

        // A=DI=0x55 (01010101), C_in=0 -> S = 0_0101010 = 0x2A
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_DI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h55,
            8'h00,
            1'b1
        );
        check_DO(8'h2A, DO, "shift_right: DI=0x55, C_in=0 -> 0x2A");

        // A=DI=0x55, C_in=1 -> S = 1_0101010 = 0xAA
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_DI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h55,
            8'h00,
            1'b1
        );
        check_DO(8'hAA, DO, "shift_right: DI=0x55, C_in=1 -> 0xAA");

        // A=KI=0x01, C_in=0 -> S = 0_0000000 = 0x00
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h01,
            1'b1
        );
        check_DO(8'h00, DO, "shift_right: KI=0x01, C_in=0 -> 0x00");

        // A=KI=0x01, C_in=1 -> S = 1_0000000 = 0x80
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h01,
            1'b1
        );
        check_DO(8'h80, DO, "shift_right: KI=0x01, C_in=1 -> 0x80");

        // A=KI=0x80, C_in=0 -> S = 0_1000000 = 0x40
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h80,
            1'b1
        );
        check_DO(8'h40, DO, "shift_right: KI=0x80, C_in=0 -> 0x40");

        // A=KI=0x80, C_in=1 -> S = 1_1000000 = 0xC0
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
        // --------------------------------------------------------
        $display("Test 4: shift_left with carry");

        // A=KI=0xAA (10101010), C_in=0 -> S = 0101010_0 = 0x54
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hAA,
            1'b1
        );
        check_DO(8'h54, DO, "shift_left: KI=0xAA, C_in=0 -> 0x54");

        // A=KI=0xAA, C_in=1 -> S = 0101010_1 = 0x55
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hAA,
            1'b1
        );
        check_DO(8'h55, DO, "shift_left: KI=0xAA, C_in=1 -> 0x55");

        // A=DI=0x55 (01010101), C_in=0 -> S = 1010101_0 = 0xAA
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_DI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h55,
            8'h00,
            1'b1
        );
        check_DO(8'hAA, DO, "shift_left: DI=0x55, C_in=0 -> 0xAA");

        // A=DI=0x55, C_in=1 -> S = 1010101_1 = 0xAB
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_DI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h55,
            8'h00,
            1'b1
        );
        check_DO(8'hAB, DO, "shift_left: DI=0x55, C_in=1 -> 0xAB");

        // A=KI=0x80 (10000000), C_in=0 -> S = 0000000_0 = 0x00
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h80,
            1'b1
        );
        check_DO(8'h00, DO, "shift_left: KI=0x80, C_in=0 -> 0x00");

        // A=KI=0x80, C_in=1 -> S = 0000000_1 = 0x01
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b1, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h80,
            1'b1
        );
        check_DO(8'h01, DO, "shift_left: KI=0x80, C_in=1 -> 0x01");

        // A=KI=0x01 (00000001), C_in=0 -> S = 0000001_0 = 0x02
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h01,
            1'b1
        );
        check_DO(8'h02, DO, "shift_left: KI=0x01, C_in=0 -> 0x02");

        // A=KI=0x01, C_in=1 -> S = 0000001_1 = 0x03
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
        // --------------------------------------------------------
        $display("Test CE gating");

        // Set W to 0xAA
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b1, D_SEL_X, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hAA,
            1'b1
        );
        check_W(8'hAA, W, "Set W to 0xAA");

        // Try to change W with CE=0
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b1, D_SEL_X, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h55,
            1'b0
        );
        check_W(8'hAA, W, "CE=0: W should not change");

        // Set DO to 0xC3
        run_cycle(
            build_op(S_SEL_SWAP_NIB, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h3C,
            1'b1
        );
        check_DO(8'hC3, DO, "Set DO to 0xC3");

        // Try to change DO with CE=0
        run_cycle(
            build_op(S_SEL_SWAP_NIB, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'h81,
            1'b0
        );
        check_DO(8'hC3, DO, "CE=0: DO should not change");

        // --------------------------------------------------------
        // Test WE_W gating
        // --------------------------------------------------------
        $display("Test WE_W gating");

        // Set W to 0xCC
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b1, D_SEL_X, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hCC,
            1'b1
        );
        check_W(8'hCC, W, "Set W to 0xCC");

        // Try operation with WE_W=0
        run_cycle(
            build_op(S_SEL_PASS_B, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_X, 1'b0, 1'b0, 2'b00),
            1'b0,
            8'h00,
            8'hDD,
            1'b1
        );
        check_W(8'hCC, W, "WE_W=0: W should not change");

        // --------------------------------------------------------
        // Test flag updates with WE_PSW
        // --------------------------------------------------------
        $display("Test flag updates with WE_PSW");

        // Set Z to 1 by performing operation with zero result and WE_PSW=1
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'h01,
            1'b1
        );
        check_Z(1'b1, Z, "Z flag should be 1 when DO=0x00 and WE_PSW=1");

        // Non-zero result with WE_PSW=1
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'hAA,
            1'b1
        );
        check_Z(1'b0, Z, "Z flag should be 0 when DO=0x55 and WE_PSW=1");

        // Set Z to 1 again
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'h01,
            1'b1
        );
        check_Z(1'b1, Z, "Set Z to 1");

        // Non-zero result with WE_PSW=0, Z should remain 1
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b0,
            8'h00,
            8'hAA,
            1'b1
        );
        check_Z(1'b1, Z, "Z should remain 1 when WE_PSW=0");

        // --------------------------------------------------------
        // Test carry flag for shift operations
        // --------------------------------------------------------
        $display("Test carry flag for shift operations");

        // Shift right: A=KI=0xAA (10101010), A[0]=0 -> C=0
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'hAA,
            1'b1
        );
        check_C(1'b0, C, "Shift right: A=0xAA, A[0]=0 -> C=0");

        // Shift right: A=KI=0x55 (01010101), A[0]=1 -> C=1
        run_cycle(
            build_op(S_SEL_SHIFT_R, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'h55,
            1'b1
        );
        check_C(1'b1, C, "Shift right: A=0x55, A[0]=1 -> C=1");

        // Shift left: A=KI=0xAA (10101010), A[7]=1 -> C=1
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'hAA,
            1'b1
        );
        check_C(1'b1, C, "Shift left: A=0xAA, A[7]=1 -> C=1");

        // Shift left: A=KI=0x55 (01010101), A[7]=0 -> C=0
        run_cycle(
            build_op(S_SEL_SHIFT_L, A_SEL_KI, B_SEL_ZERO, 1'b0, 1'b0, 1'b0, D_SEL_S, 1'b0, 1'b0, 2'b11),
            1'b1,
            8'h00,
            8'h55,
            1'b1
        );
        check_C(1'b0, C, "Shift left: A=0x55, A[7]=0 -> C=0");

        // --------------------------------------------------------
        // Test DC and g are not X after operations
        // --------------------------------------------------------
        $display("Test DC and g are not X");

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
