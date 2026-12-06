module tb_REQ_ALU_SHIFT_ROTATE;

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

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // ALU_Op bit mapping constants
    localparam logic [1:0] S_SEL_PASS_B      = 2'b00;
    localparam logic [1:0] S_SEL_SWAP_NIB    = 2'b01;
    localparam logic [1:0] S_SEL_SHIFT_RIGHT = 2'b10;
    localparam logic [1:0] S_SEL_SHIFT_LEFT  = 2'b11;

    localparam logic [1:0] LU_OP_AND = 2'b00;
    localparam logic [1:0] LU_OP_OR  = 2'b01;
    localparam logic [1:0] LU_OP_XOR = 2'b10;
    localparam logic [1:0] LU_OP_NOT = 2'b11;

    localparam logic [1:0] D_SEL_S = 2'b00;
    localparam logic [1:0] D_SEL_V = 2'b01;
    localparam logic [1:0] D_SEL_U = 2'b10;
    localparam logic [1:0] D_SEL_X = 2'b11;

    localparam logic [1:0] A_SEL_KI = 2'b00;
    localparam logic [1:0] A_SEL_DI = 2'b01;
    localparam logic [1:0] A_SEL_W  = 2'b10;
    localparam logic [1:0] A_SEL_0  = 2'b11;

    // Task to apply reset
    task automatic apply_reset;
        Rst    <= 1'b1;
        CE     <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI     <= 8'h00;
        KI     <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst    <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Function to build ALU_Op for S operations
    function automatic logic [11:0] build_alu_op(
        input logic [1:0] s_sel,
        input logic [1:0] a_sel,
        input logic       b_sel,
        input logic       b_inv,
        input logic       c_in,
        input logic       we_w
    );
        logic [11:0] op;
        op = 12'h000;
        op[1:0] = s_sel;
        op[3:2] = LU_OP_AND;
        op[5:4] = D_SEL_S;
        op[7:6] = a_sel;
        op[8]   = b_sel;
        op[9]   = b_inv;
        op[10]  = c_in;
        op[11]  = we_w;
        return op;
    endfunction

    // Task to load W register with a known value
    // Uses OR operation: V = A | B, with A=KI, B=0, then writes V to W
    task automatic load_w(input logic [7:0] val);
        // ALU_Op: WE_W=1, C_In=0, B_Inv=0, B_Sel=1(0), A_Sel=KI, D_Sel=V, LU_Op=OR, S_Sel=00
        // Bit mapping: 11:1, 10:0, 9:0, 8:1, 7:6:00, 5:4:01, 3:2:01, 1:0:00
        KI     <= val;
        DI     <= 8'h00;
        ALU_Op <= 12'h924;
        WE_PSW <= 1'b0;
        CE     <= 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        CE     <= 1'b0;
        @(negedge Clk);
    endtask

    // Task to set C flag using addition
    // Uses X = A + Y + C_In, with WE_PSW=1 and C_Sel selecting C7
    // ALU_Op[10] assumed to be C_Sel (1 = use C7)
    task automatic set_c(input logic val);
        // Build ALU_Op for addition: A_Sel=KI, B_Sel=1(0), B_Inv=0, C_In=val, D_Sel=X, WE_PSW handled separately
        // ALU_Op: WE_W=0, C_In=val, B_Inv=0, B_Sel=1, A_Sel=KI, D_Sel=X, LU_Op=00, S_Sel=00
        // Bit 11:0, 10:val, 9:0, 8:1, 7:6:00, 5:4:11, 3:2:00, 1:0:00
        if (val) begin
            KI     <= 8'hFF;
            ALU_Op <= {1'b0, 1'b1, 1'b0, 1'b1, A_SEL_KI, D_SEL_X, 2'b00, 2'b00};
        end else begin
            KI     <= 8'h00;
            ALU_Op <= {1'b0, 1'b0, 1'b0, 1'b1, A_SEL_KI, D_SEL_X, 2'b00, 2'b00};
        end
        WE_PSW <= 1'b1;
        CE     <= 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        CE     <= 1'b0;
        WE_PSW <= 1'b0;
        @(negedge Clk);
    endtask

    // Task to run a single S operation and check DO and optionally W
    // All arguments are positional to avoid Icarus Verilog named port issues
    task automatic check_s_operation(
        input string        desc,
        input logic [1:0]   s_sel,
        input logic [1:0]   a_sel,
        input logic         b_sel,
        input logic         b_inv,
        input logic         c_in,
        input logic         we_w,
        input logic [7:0]   ki_val,
        input logic [7:0]   di_val,
        input logic [7:0]   expected_do,
        input logic [7:0]   expected_w,
        input logic         check_w
    );
        // Set inputs
        KI     <= ki_val;
        DI     <= di_val;
        ALU_Op <= build_alu_op(s_sel, a_sel, b_sel, b_inv, c_in, we_w);
        WE_PSW <= 1'b0;
        CE     <= 1'b1;

        @(posedge Clk);
        @(negedge Clk);

        // Check DO
        if (DO !== expected_do) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DO mismatch. Expected %h, got %h",
                   desc, expected_do, DO);
        end

        // Check W if required
        if (check_w) begin
            if (W !== expected_w) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: W mismatch. Expected %h, got %h",
                       desc, expected_w, W);
            end
        end

        CE <= 1'b0;
        @(negedge Clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk    = 0;
        Rst    = 1;
        CE     = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;

        // Apply reset
        apply_reset;

        // After reset, assume W=0, C=0. Set W to known values for tests.

        // ============================================
        // Test 1: pass_b (S_Sel = 00)
        // S = B (optionally inverted)
        // ============================================

        // Set W = A5
        load_w(8'hA5);

        // pass_b with B=W (B_Sel=0), no invert
        check_s_operation(
            "pass_b (B=W)",
            S_SEL_PASS_B, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'hA5, 8'hA5, 1'b0
        );

        // pass_b with B=0 (B_Sel=1)
        check_s_operation(
            "pass_b (B=0)",
            S_SEL_PASS_B, A_SEL_KI, 1'b1, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'h00, 8'hA5, 1'b0
        );

        // pass_b with B=W, inverted (~A5 = 5A)
        check_s_operation(
            "pass_b (B=W, inverted)",
            S_SEL_PASS_B, A_SEL_KI, 1'b0, 1'b1, 1'b0, 1'b0,
            8'h00, 8'h00, 8'h5A, 8'hA5, 1'b0
        );

        // pass_b with B=0, inverted (~00 = FF)
        check_s_operation(
            "pass_b (B=0, inverted)",
            S_SEL_PASS_B, A_SEL_KI, 1'b1, 1'b1, 1'b0, 1'b0,
            8'h00, 8'h00, 8'hFF, 8'hA5, 1'b0
        );

        // ============================================
        // Test 2: swap_nibbles (S_Sel = 01)
        // S = {A[3:0], A[7:4]}
        // ============================================

        // A = KI = 3C -> S = C3
        check_s_operation(
            "swap_nibbles (A=KI=3C)",
            S_SEL_SWAP_NIB, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h3C, 8'h00, 8'hC3, 8'hA5, 1'b0
        );

        // A = DI = 0F -> S = F0
        check_s_operation(
            "swap_nibbles (A=DI=0F)",
            S_SEL_SWAP_NIB, A_SEL_DI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h0F, 8'hF0, 8'hA5, 1'b0
        );

        // A = KI = 00 -> S = 00
        check_s_operation(
            "swap_nibbles (A=00)",
            S_SEL_SWAP_NIB, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'h00, 8'hA5, 1'b0
        );

        // A = KI = FF -> S = FF
        check_s_operation(
            "swap_nibbles (A=FF)",
            S_SEL_SWAP_NIB, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'hFF, 8'h00, 8'hFF, 8'hA5, 1'b0
        );

        // A = KI = 12 -> S = 21
        check_s_operation(
            "swap_nibbles (A=12)",
            S_SEL_SWAP_NIB, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h12, 8'h00, 8'h21, 8'hA5, 1'b0
        );

        // ============================================
        // Test 3: shift_right with carry (S_Sel = 10)
        // S = {C_in, B[7:1]}
        // ============================================

        // Set W = 96 (10010110)
        load_w(8'h96);

        // C_in=0 -> S = {0, 1001011} = 01001011 = 4B
        check_s_operation(
            "shift_right (C_in=0, W=96)",
            S_SEL_SHIFT_RIGHT, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'h4B, 8'h96, 1'b0
        );

        // C_in=1 -> S = {1, 1001011} = 11001011 = CB
        check_s_operation(
            "shift_right (C_in=1, W=96)",
            S_SEL_SHIFT_RIGHT, A_SEL_KI, 1'b0, 1'b0, 1'b1, 1'b0,
            8'h00, 8'h00, 8'hCB, 8'h96, 1'b0
        );

        // W = 00, C_in=0 -> S = 00
        load_w(8'h00);
        check_s_operation(
            "shift_right (C_in=0, W=00)",
            S_SEL_SHIFT_RIGHT, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'h00, 8'h00, 1'b0
        );

        // W = 00, C_in=1 -> S = 80
        check_s_operation(
            "shift_right (C_in=1, W=00)",
            S_SEL_SHIFT_RIGHT, A_SEL_KI, 1'b0, 1'b0, 1'b1, 1'b0,
            8'h00, 8'h00, 8'h80, 8'h00, 1'b0
        );

        // W = FF, C_in=0 -> S = 7F
        load_w(8'hFF);
        check_s_operation(
            "shift_right (C_in=0, W=FF)",
            S_SEL_SHIFT_RIGHT, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'h7F, 8'hFF, 1'b0
        );

        // W = FF, C_in=1 -> S = FF
        check_s_operation(
            "shift_right (C_in=1, W=FF)",
            S_SEL_SHIFT_RIGHT, A_SEL_KI, 1'b0, 1'b0, 1'b1, 1'b0,
            8'h00, 8'h00, 8'hFF, 8'hFF, 1'b0
        );

        // W = 01, C_in=0 -> S = 00
        load_w(8'h01);
        check_s_operation(
            "shift_right (C_in=0, W=01)",
            S_SEL_SHIFT_RIGHT, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'h00, 8'h01, 1'b0
        );

        // W = 01, C_in=1 -> S = 80
        check_s_operation(
            "shift_right (C_in=1, W=01)",
            S_SEL_SHIFT_RIGHT, A_SEL_KI, 1'b0, 1'b0, 1'b1, 1'b0,
            8'h00, 8'h00, 8'h80, 8'h01, 1'b0
        );

        // W = 80, C_in=0 -> S = 40
        load_w(8'h80);
        check_s_operation(
            "shift_right (C_in=0, W=80)",
            S_SEL_SHIFT_RIGHT, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'h40, 8'h80, 1'b0
        );

        // W = 80, C_in=1 -> S = C0
        check_s_operation(
            "shift_right (C_in=1, W=80)",
            S_SEL_SHIFT_RIGHT, A_SEL_KI, 1'b0, 1'b0, 1'b1, 1'b0,
            8'h00, 8'h00, 8'hC0, 8'h80, 1'b0
        );

        // ============================================
        // Test 4: shift_left with carry (S_Sel = 11)
        // S = {B[6:0], C_in}
        // ============================================

        // W = 96 (10010110), C_in=0 -> S = {0010110, 0} = 00101100 = 2C
        load_w(8'h96);
        check_s_operation(
            "shift_left (C_in=0, W=96)",
            S_SEL_SHIFT_LEFT, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'h2C, 8'h96, 1'b0
        );

        // W = 96, C_in=1 -> S = {0010110, 1} = 00101101 = 2D
        check_s_operation(
            "shift_left (C_in=1, W=96)",
            S_SEL_SHIFT_LEFT, A_SEL_KI, 1'b0, 1'b0, 1'b1, 1'b0,
            8'h00, 8'h00, 8'h2D, 8'h96, 1'b0
        );

        // W = 00, C_in=0 -> S = 00
        load_w(8'h00);
        check_s_operation(
            "shift_left (C_in=0, W=00)",
            S_SEL_SHIFT_LEFT, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'h00, 8'h00, 1'b0
        );

        // W = 00, C_in=1 -> S = 01
        check_s_operation(
            "shift_left (C_in=1, W=00)",
            S_SEL_SHIFT_LEFT, A_SEL_KI, 1'b0, 1'b0, 1'b1, 1'b0,
            8'h00, 8'h00, 8'h01, 8'h00, 1'b0
        );

        // W = FF, C_in=0 -> S = FE
        load_w(8'hFF);
        check_s_operation(
            "shift_left (C_in=0, W=FF)",
            S_SEL_SHIFT_LEFT, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'hFE, 8'hFF, 1'b0
        );

        // W = FF, C_in=1 -> S = FF
        check_s_operation(
            "shift_left (C_in=1, W=FF)",
            S_SEL_SHIFT_LEFT, A_SEL_KI, 1'b0, 1'b0, 1'b1, 1'b0,
            8'h00, 8'h00, 8'hFF, 8'hFF, 1'b0
        );

        // W = 80, C_in=0 -> S = 00
        load_w(8'h80);
        check_s_operation(
            "shift_left (C_in=0, W=80)",
            S_SEL_SHIFT_LEFT, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'h00, 8'h80, 1'b0
        );

        // W = 80, C_in=1 -> S = 01
        check_s_operation(
            "shift_left (C_in=1, W=80)",
            S_SEL_SHIFT_LEFT, A_SEL_KI, 1'b0, 1'b0, 1'b1, 1'b0,
            8'h00, 8'h00, 8'h01, 8'h80, 1'b0
        );

        // W = 01, C_in=0 -> S = 02
        load_w(8'h01);
        check_s_operation(
            "shift_left (C_in=0, W=01)",
            S_SEL_SHIFT_LEFT, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b0,
            8'h00, 8'h00, 8'h02, 8'h01, 1'b0
        );

        // W = 01, C_in=1 -> S = 03
        check_s_operation(
            "shift_left (C_in=1, W=01)",
            S_SEL_SHIFT_LEFT, A_SEL_KI, 1'b0, 1'b0, 1'b1, 1'b0,
            8'h00, 8'h00, 8'h03, 8'h01, 1'b0
        );

        // ============================================
        // Test 5: S operations with WE_W=1 (write to W)
        // ============================================

        // Set W = 5A, then pass_b with B=W, inverted, WE_W=1 -> W should become ~5A = A5
        load_w(8'h5A);
        check_s_operation(
            "pass_b (B=W, inverted, WE_W=1)",
            S_SEL_PASS_B, A_SEL_KI, 1'b0, 1'b1, 1'b0, 1'b1,
            8'h00, 8'h00, 8'hA5, 8'hA5, 1'b1
        );

        // Now W = A5. swap_nibbles with A=KI=3C, WE_W=1 -> W should become C3
        check_s_operation(
            "swap_nibbles (WE_W=1)",
            S_SEL_SWAP_NIB, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b1,
            8'h3C, 8'h00, 8'hC3, 8'hC3, 1'b1
        );

        // Now W = C3. shift_right with C_in=0, WE_W=1 -> W should become 61
        check_s_operation(
            "shift_right (WE_W=1)",
            S_SEL_SHIFT_RIGHT, A_SEL_KI, 1'b0, 1'b0, 1'b0, 1'b1,
            8'h00, 8'h00, 8'h61, 8'h61, 1'b1
        );

        // Now W = 61. shift_left with C_in=1, WE_W=1 -> W should become C3
        check_s_operation(
            "shift_left (WE_W=1)",
            S_SEL_SHIFT_LEFT, A_SEL_KI, 1'b0, 1'b0, 1'b1, 1'b1,
            8'h00, 8'h00, 8'hC3, 8'hC3, 1'b1
        );

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_ALU_SHIFT_ROTATE]");
        $finish;
    end

endmodule
