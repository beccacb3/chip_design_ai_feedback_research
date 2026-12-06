// Testbench for P16C5x_ALU
// Covers all requirement groups from the specification
// Uses Icarus Verilog compatible SystemVerilog constructs

`timescale 1ns / 1ps

module tb_P16C5x_ALU;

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

    // Expected state tracking
    reg [7:0]  exp_DO;
    reg [7:0]  exp_W;
    reg        exp_Z;
    reg        exp_DC;
    reg        exp_C;
    reg        exp_g;
    reg        exp_Z_Tst;

    // Helper function to compute expected results
    function automatic [7:0] compute_A(input [11:0] op, input [7:0] di, input [7:0] ki);
        // A_Sel is ALU_Op[10]: 0 = KI, 1 = DI
        if (op[10]) compute_A = di;
        else        compute_A = ki;
    endfunction

    function automatic [7:0] compute_B(input [11:0] op, input [7:0] w_reg);
        // B_Sel is ALU_Op[11]: 0 = W, 1 = 0
        if (op[11]) compute_B = 8'h00;
        else        compute_B = w_reg;
    endfunction

    function automatic [7:0] compute_Y(input [11:0] op, input [7:0] b_val);
        // B_Inv is ALU_Op[4]: 0 = B, 1 = ~B
        if (op[4]) compute_Y = ~b_val;
        else       compute_Y = b_val;
    endfunction

    function automatic [8:0] compute_add(input [7:0] a, input [7:0] y, input c_in);
        reg [8:0] sum;
        sum = {1'b0, a} + {1'b0, y} + {8'd0, c_in};
        compute_add = sum;
    endfunction

    function automatic compute_C3(input [7:0] a, input [7:0] y, input c_in);
        reg [4:0] lower_sum;
        lower_sum = {1'b0, a[3:0]} + {1'b0, y[3:0]} + {4'd0, c_in};
        compute_C3 = lower_sum[4];
    endfunction

    function automatic compute_C7(input [7:0] a, input [7:0] y, input c_in);
        reg [4:0] upper_sum;
        reg        c3_val;
        c3_val = compute_C3(a, y, c_in);
        upper_sum = {1'b0, a[7:4]} + {1'b0, y[7:4]} + {4'd0, c3_val};
        compute_C7 = upper_sum[4];
    endfunction

    function automatic [7:0] compute_V(input [11:0] op, input [7:0] a, input [7:0] b_val);
        // LU_Op = ALU_Op[1:0]
        case (op[1:0])
            2'b00:   compute_V = ~a;           // NOT A
            2'b01:   compute_V = a | b_val;    // A OR B
            2'b10:   compute_V = a & b_val;    // A AND B
            2'b11:   compute_V = a ^ b_val;    // A XOR B
            default: compute_V = 8'h00;
        endcase
    endfunction

    function automatic [7:0] compute_S(input [11:0] op, input [7:0] a, input [7:0] b_val, input c_flag);
        // S_Sel = ALU_Op[1:0]
        case (op[1:0])
            2'b00:   compute_S = b_val;                        // pass B
            2'b01:   compute_S = {a[3:0], a[7:4]};            // swap nibbles of A
            2'b10:   compute_S = {c_flag, b_val[7:1]};        // shift right with carry
            2'b11:   compute_S = {b_val[6:0], c_flag};        // shift left with carry
            default: compute_S = 8'h00;
        endcase
    endfunction

    function automatic [7:0] compute_Msk(input [2:0] bit_sel);
        compute_Msk = 8'h01 << bit_sel;
    endfunction

    function automatic [7:0] compute_U(input [11:0] op, input [7:0] di);
        reg [7:0] msk;
        msk = compute_Msk(op[2:0]);
        // Set = ALU_Op[3]: 0 = clear bit, 1 = set bit
        if (op[3]) compute_U = di | msk;
        else       compute_U = di & ~msk;
    endfunction

    function automatic compute_T(input [11:0] op, input [7:0] di);
        reg [7:0] msk;
        msk = compute_Msk(op[2:0]);
        compute_T = (di & msk) != 8'h00;
    endfunction

    function automatic compute_g(input [11:0] op, input [7:0] di);
        reg t_val;
        // Tst = ALU_Op[8]
        if (op[8]) begin
            t_val = compute_T(op, di);
            // Set = ALU_Op[3]: 0 = test clear, 1 = test set
            if (op[3]) compute_g = t_val;       // test if bit is set
            else       compute_g = ~t_val;      // test if bit is clear
        end else begin
            compute_g = 1'b0;
        end
    endfunction

    function automatic [7:0] compute_DO(input [11:0] op, input [7:0] x, input [7:0] v, input [7:0] s, input [7:0] u);
        // D_Sel = ALU_Op[7:6]
        case (op[7:6])
            2'b00:   compute_DO = x;   // addition result
            2'b01:   compute_DO = v;   // logical result
            2'b10:   compute_DO = s;   // shift/rotate result
            2'b11:   compute_DO = u;   // bit manipulation result
            default: compute_DO = 8'h00;
        endcase
    endfunction

    function automatic compute_WE_W(input [11:0] op);
        // WE_W = ALU_Op[9]
        compute_WE_W = op[9];
    endfunction

    function automatic compute_Z_Sel(input [11:0] op);
        // Z_Sel = ALU_Op[5]
        compute_Z_Sel = op[5];
    endfunction

    function automatic compute_DC_Sel(input [11:0] op);
        // DC_Sel = ALU_Op[5] & ALU_Op[4]
        compute_DC_Sel = op[5] & op[4];
    endfunction

    function automatic compute_C_Sel(input [11:0] op);
        // C_Sel = ALU_Op[5] & ALU_Op[4]
        compute_C_Sel = op[5] & op[4];
    endfunction

    function automatic compute_S_Dir(input [11:0] op);
        // S_Dir = ALU_Op[3]
        compute_S_Dir = op[3];
    endfunction

    // Task to apply stimulus and check results after clock edge
    task automatic apply_and_check(
        input [11:0] op,
        input        we_psw,
        input [7:0]  di,
        input [7:0]  ki,
        input        ce,
        input [7:0]  current_w,
        input        current_c,
        input        current_z,
        input        current_dc,
        input        check_after_edge
    );
        reg [7:0]  a_val, b_val, y_val;
        reg [8:0]  add_result;
        reg        c3_val, c7_val;
        reg [7:0]  v_val, s_val, u_val, x_val;
        reg [7:0]  expected_do;
        reg        expected_g;
        reg        expected_z_tst;
        reg        we_w;
        reg        z_sel, dc_sel, c_sel;
        reg        s_dir;
        reg [7:0]  expected_w;
        reg        expected_z, expected_dc, expected_c;

        // Apply inputs with setup time before clock edge
        ALU_Op  = op;
        WE_PSW  = we_psw;
        DI      = di;
        KI      = ki;
        CE      = ce;
        #2; // Setup time

        // Compute expected combinational outputs
        a_val = compute_A(op, di, ki);
        b_val = compute_B(op, current_w);
        y_val = compute_Y(op, b_val);
        add_result = compute_add(a_val, y_val, current_c);
        x_val = add_result[7:0];
        c3_val = compute_C3(a_val, y_val, current_c);
        c7_val = compute_C7(a_val, y_val, current_c);
        v_val = compute_V(op, a_val, b_val);
        s_val = compute_S(op, a_val, b_val, current_c);
        u_val = compute_U(op, di);
        expected_do = compute_DO(op, x_val, v_val, s_val, u_val);
        expected_g = compute_g(op, di);
        expected_z_tst = (expected_do == 8'h00);

        // Check combinational outputs after a short delay
        #1;
        if (g !== expected_g) begin
            $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: g mismatch. Expected %b, got %b", expected_g, g);
        end
        if (Z_Tst !== expected_z_tst) begin
            $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: Z_Tst mismatch. Expected %b, got %b", expected_z_tst, Z_Tst);
        end

        // Compute expected sequential updates
        we_w = compute_WE_W(op);
        z_sel = compute_Z_Sel(op);
        dc_sel = compute_DC_Sel(op);
        c_sel = compute_C_Sel(op);
        s_dir = compute_S_Dir(op);

        // Expected W
        if (ce && we_w)
            expected_w = expected_do;
        else
            expected_w = current_w;

        // Expected Z
        if (ce) begin
            if (z_sel)
                expected_z = expected_z_tst;
            else if (we_psw)
                expected_z = expected_do[2];
            else
                expected_z = current_z;
        end else begin
            expected_z = current_z;
        end

        // Expected DC
        if (ce) begin
            if (dc_sel)
                expected_dc = c3_val;
            else if (we_psw)
                expected_dc = expected_do[1];
            else
                expected_dc = current_dc;
        end else begin
            expected_dc = current_dc;
        end

        // Expected C
        if (ce) begin
            if (c_sel) begin
                // C_Sel set: C receives C7 for addition or selected operand bit for other output modes
                // For addition (D_Sel=00), C = C7
                // For other modes, C = S_Dir ? A[7] : A[0]
                if (op[7:6] == 2'b00)
                    expected_c = c7_val;
                else if (s_dir)
                    expected_c = a_val[7];
                else
                    expected_c = a_val[0];
            end else if (we_psw) begin
                expected_c = expected_do[0];
            end else begin
                expected_c = current_c;
            end
        end else begin
            expected_c = current_c;
        end

        // Wait for clock edge if needed
        if (check_after_edge) begin
            @(posedge Clk);
            #1; // Allow propagation

            // Check sequential outputs
            if (DO !== expected_do) begin
                $fatal(1, "FAIL [REQ_ALU_OUTPUT_SELECTION]: DO mismatch. Expected %h, got %h", expected_do, DO);
            end
            if (W !== expected_w) begin
                $fatal(1, "FAIL [REQ_ALU_W_REGISTER_UPDATE]: W mismatch. Expected %h, got %h", expected_w, W);
            end
            if (Z !== expected_z) begin
                $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: Z mismatch. Expected %b, got %b", expected_z, Z);
            end
            if (DC !== expected_dc) begin
                $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: DC mismatch. Expected %b, got %b", expected_dc, DC);
            end
            if (C !== expected_c) begin
                $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: C mismatch. Expected %b, got %b", expected_c, C);
            end

            // Update tracking variables
            exp_DO = expected_do;
            exp_W  = expected_w;
            exp_Z  = expected_z;
            exp_DC = expected_dc;
            exp_C  = expected_c;
            exp_g  = expected_g;
            exp_Z_Tst = expected_z_tst;
        end else begin
            // For reset, check immediately after deassertion
            exp_DO = expected_do;
            exp_W  = expected_w;
            exp_Z  = expected_z;
            exp_DC = expected_dc;
            exp_C  = expected_c;
            exp_g  = expected_g;
            exp_Z_Tst = expected_z_tst;
        end
    endtask

    // Task to apply reset with proper setup time
    task automatic apply_reset();
        // Assert reset with setup time before clock edge
        // Reset is already asserted from initial block, just need to ensure
        // it's stable and then deassert it properly
        Rst = 1'b1;
        CE = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI = 8'h00;
        KI = 8'h00;
        #2; // Ensure reset is stable before clock edge
        @(posedge Clk);
        #1;
        // Check reset values after clock edge with reset active
        if (DO !== 8'h00) $fatal(1, "FAIL [REQ_ALU_OUTPUT_SELECTION]: DO not cleared on reset. Got %h", DO);
        if (W  !== 8'h00) $fatal(1, "FAIL [REQ_ALU_W_REGISTER_UPDATE]: W not cleared on reset. Got %h", W);
        if (Z  !== 1'b0)  $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: Z not cleared on reset. Got %b", Z);
        if (DC !== 1'b0)  $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: DC not cleared on reset. Got %b", DC);
        if (C  !== 1'b0)  $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: C not cleared on reset. Got %b", C);

        // Initialize tracking
        exp_DO = 8'h00;
        exp_W  = 8'h00;
        exp_Z  = 1'b0;
        exp_DC = 1'b0;
        exp_C  = 1'b0;
        exp_g  = 1'b0;
        exp_Z_Tst = 1'b1; // DO is zero

        // Deassert reset with setup time
        Rst = 1'b0;
        #2;
        @(posedge Clk);
        #1;
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Assert reset at time 0 to ensure proper initialization
        Rst = 1'b1;
        CE = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI = 8'h00;
        KI = 8'h00;

        // Wait for first clock edge with reset asserted to clear all registers
        #2;
        @(posedge Clk);
        #1;

        // Check reset values after first clock edge
        if (DO !== 8'h00) $fatal(1, "FAIL [REQ_ALU_OUTPUT_SELECTION]: DO not cleared on reset. Got %h", DO);
        if (W  !== 8'h00) $fatal(1, "FAIL [REQ_ALU_W_REGISTER_UPDATE]: W not cleared on reset. Got %h", W);
        if (Z  !== 1'b0)  $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: Z not cleared on reset. Got %b", Z);
        if (DC !== 1'b0)  $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: DC not cleared on reset. Got %b", DC);
        if (C  !== 1'b0)  $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: C not cleared on reset. Got %b", C);

        // Initialize tracking
        exp_DO = 8'h00;
        exp_W  = 8'h00;
        exp_Z  = 1'b0;
        exp_DC = 1'b0;
        exp_C  = 1'b0;
        exp_g  = 1'b0;
        exp_Z_Tst = 1'b1; // DO is zero

        // Deassert reset with setup time
        Rst = 1'b0;
        #2;
        @(posedge Clk);
        #1;

        // ============================================
        // [REQ_ALU_OPERAND_SELECTION] Tests
        // ============================================
        $display("Testing REQ_ALU_OPERAND_SELECTION");

        // a_sel_immediate: A_Sel=0 selects KI
        // Use logical AND to observe A selection (A AND B with B=FF to pass A)
        // ALU_Op: B_Sel=0 (W), B_Inv=0, LU_Op=10 (AND), D_Sel=01 (logical), WE_W=1, CE=1
        // Set W to FF so B=FF, then A AND FF = A
        // First, set W to FF via addition of KI=FF, B=0
        apply_and_check(12'h200, 1'b0, 8'h00, 8'hFF, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // A=KI=FF, B=W=0, Y=0, X=FF, D_Sel=00, WE_W=1 -> W=FF
        // Now test A_Sel=0 (KI): ALU_Op[10]=0, ALU_Op[11]=0 (B=W), ALU_Op[4]=0, ALU_Op[1:0]=10 (AND), ALU_Op[7:6]=01 (V), ALU_Op[9]=0
        // KI=55, W=FF -> A=55, B=FF, V=55&FF=55
        apply_and_check(12'h042, 1'b0, 8'h00, 8'h55, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h55) $fatal(1, "FAIL [REQ_ALU_OPERAND_SELECTION]: a_sel_immediate failed. Expected 55, got %h", DO);

        // a_sel_data_input: A_Sel=1 selects DI
        // ALU_Op[10]=1, same other settings. DI=AA, W=FF -> A=AA, B=FF, V=AA&FF=AA
        apply_and_check(12'h442, 1'b0, 8'hAA, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'hAA) $fatal(1, "FAIL [REQ_ALU_OPERAND_SELECTION]: a_sel_data_input failed. Expected AA, got %h", DO);

        // b_sel_w_register: B_Sel=0 selects W
        // Already tested above, W=FF used as B

        // b_sel_zero: B_Sel=1 selects 0
        // ALU_Op[11]=1, A=KI=55, B=0, V=55&0=00
        apply_and_check(12'h842, 1'b0, 8'h00, 8'h55, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h00) $fatal(1, "FAIL [REQ_ALU_OPERAND_SELECTION]: b_sel_zero failed. Expected 00, got %h", DO);

        // b_inverted: B_Inv=1 inverts B
        // ALU_Op[4]=1, B_Sel=0 (W=FF), B_Inv=1 -> Y=00, A=KI=55, V=55&00=00
        apply_and_check(12'h052, 1'b0, 8'h00, 8'h55, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h00) $fatal(1, "FAIL [REQ_ALU_OPERAND_SELECTION]: b_inverted failed. Expected 00, got %h", DO);

        // b_not_inverted: B_Inv=0
        // Already covered in previous tests

        // ============================================
        // [REQ_ALU_ADDITION] Tests
        // ============================================
        $display("Testing REQ_ALU_ADDITION");

        // Set W to 00 for clean addition tests
        apply_and_check(12'h200, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // W=00

        // lower_nibble_add: A=03, B=W=00, Y=00, C_In=0 -> X=03, C3=0
        // ALU_Op: A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0, D_Sel=00 (add), WE_W=0
        apply_and_check(12'h000, 1'b0, 8'h00, 8'h03, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h03) $fatal(1, "FAIL [REQ_ALU_ADDITION]: lower_nibble_add failed. Expected 03, got %h", DO);
        // DC should be 0 (no digit carry)
        if (DC !== 1'b0) $fatal(1, "FAIL [REQ_ALU_ADDITION]: lower_nibble_carry DC should be 0. Got %b", DC);

        // lower_nibble_carry: A=0F, B=W=00, Y=00, C_In=1 -> X=10, C3=1
        // Need C=1 first. Set C via PSW write: use WE_PSW with DO[0]=1
        apply_and_check(12'h200, 1'b1, 8'h01, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // DO=01, WE_PSW=1 -> C=1, Z=DO[2]=0, DC=DO[1]=0
        // Now test addition with C_In=1: A=0F, B=00, Y=00, C_In=1 -> X=10, C3=1
        // Need DC_Sel set to capture C3. ALU_Op[5:4]=11 for DC_Sel
        apply_and_check(12'h030, 1'b0, 8'h00, 8'h0F, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h10) $fatal(1, "FAIL [REQ_ALU_ADDITION]: lower_nibble_carry DO failed. Expected 10, got %h", DO);
        if (DC !== 1'b1) $fatal(1, "FAIL [REQ_ALU_ADDITION]: lower_nibble_carry DC failed. Expected 1, got %b", DC);

        // upper_nibble_add: A=30, B=00, Y=00, C_In=0 -> X=30, C7=0
        apply_and_check(12'h000, 1'b0, 8'h00, 8'h30, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h30) $fatal(1, "FAIL [REQ_ALU_ADDITION]: upper_nibble_add failed. Expected 30, got %h", DO);
        if (C !== 1'b0) $fatal(1, "FAIL [REQ_ALU_ADDITION]: upper_nibble_carry C should be 0. Got %b", C);

        // upper_nibble_carry: A=F0, B=10, Y=10, C_In=0 -> X=00, C7=1
        // Set W=10 first
        apply_and_check(12'h200, 1'b0, 8'h00, 8'h10, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // W=10
        // Now A=KI=F0, B=W=10, Y=10, C_In=0 -> X=00, C7=1
        // Need C_Sel set to capture C7: ALU_Op[5:4]=11
        apply_and_check(12'h030, 1'b0, 8'h00, 8'hF0, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h00) $fatal(1, "FAIL [REQ_ALU_ADDITION]: upper_nibble_carry DO failed. Expected 00, got %h", DO);
        if (C !== 1'b1) $fatal(1, "FAIL [REQ_ALU_ADDITION]: upper_nibble_carry C failed. Expected 1, got %b", C);

        // carry_in_set: Already tested with C_In=1 above

        // ============================================
        // [REQ_ALU_LOGICAL_OPERATIONS] Tests
        // ============================================
        $display("Testing REQ_ALU_LOGICAL_OPERATIONS");

        // Set W=0F for logical tests
        apply_and_check(12'h200, 1'b0, 8'h00, 8'h0F, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // W=0F

        // not_operation: LU_Op=00 -> V = ~A. A=KI=55 -> V=AA
        // ALU_Op: A_Sel=0, B_Sel=0, B_Inv=0, LU_Op=00, D_Sel=01 (logical)
        apply_and_check(12'h040, 1'b0, 8'h00, 8'h55, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'hAA) $fatal(1, "FAIL [REQ_ALU_LOGICAL_OPERATIONS]: not_operation failed. Expected AA, got %h", DO);

        // or_operation: LU_Op=01 -> V = A | B. A=KI=33, B=W=0F -> V=3F
        apply_and_check(12'h041, 1'b0, 8'h00, 8'h33, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h3F) $fatal(1, "FAIL [REQ_ALU_LOGICAL_OPERATIONS]: or_operation failed. Expected 3F, got %h", DO);

        // and_operation: LU_Op=10 -> V = A & B. A=KI=33, B=W=0F -> V=03
        apply_and_check(12'h042, 1'b0, 8'h00, 8'h33, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h03) $fatal(1, "FAIL [REQ_ALU_LOGICAL_OPERATIONS]: and_operation failed. Expected 03, got %h", DO);

        // xor_operation: LU_Op=11 -> V = A ^ B. A=KI=33, B=W=0F -> V=3C
        apply_and_check(12'h043, 1'b0, 8'h00, 8'h33, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h3C) $fatal(1, "FAIL [REQ_ALU_LOGICAL_OPERATIONS]: xor_operation failed. Expected 3C, got %h", DO);

        // ============================================
        // [REQ_ALU_SHIFT_ROTATE] Tests
        // ============================================
        $display("Testing REQ_ALU_SHIFT_ROTATE");

        // Set W=AA, C=1 for shift tests
        apply_and_check(12'h200, 1'b0, 8'h00, 8'hAA, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // W=AA
        // Set C=1 via PSW
        apply_and_check(12'h200, 1'b1, 8'h01, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // C=1

        // pass_b: S_Sel=00 -> S = B. B=W=AA -> S=AA
        // ALU_Op: D_Sel=10 (shift), S_Sel=00
        apply_and_check(12'h080, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'hAA) $fatal(1, "FAIL [REQ_ALU_SHIFT_ROTATE]: pass_b failed. Expected AA, got %h", DO);

        // swap_nibbles: S_Sel=01 -> S = {A[3:0], A[7:4]}. A=KI=12 -> S=21
        apply_and_check(12'h081, 1'b0, 8'h00, 8'h12, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h21) $fatal(1, "FAIL [REQ_ALU_SHIFT_ROTATE]: swap_nibbles failed. Expected 21, got %h", DO);

        // shift_right: S_Sel=10 -> S = {C, B[7:1]}. B=W=AA, C=1 -> S=D5
        apply_and_check(12'h082, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'hD5) $fatal(1, "FAIL [REQ_ALU_SHIFT_ROTATE]: shift_right failed. Expected D5, got %h", DO);

        // shift_left: S_Sel=11 -> S = {B[6:0], C}. B=W=AA, C=1 -> S=55
        apply_and_check(12'h083, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h55) $fatal(1, "FAIL [REQ_ALU_SHIFT_ROTATE]: shift_left failed. Expected 55, got %h", DO);

        // ============================================
        // [REQ_ALU_BIT_MANIPULATION] Tests
        // ============================================
        $display("Testing REQ_ALU_BIT_MANIPULATION");

        // Test bit masks for all 8 bits
        // bit0_mask: Bit=000 -> Msk=01
        // ALU_Op: D_Sel=11 (bit manip), Set=1 (set), Bit=000
        // DI=00, set bit0 -> U=01
        apply_and_check(12'h0C8, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h01) $fatal(1, "FAIL [REQ_ALU_BIT_MANIPULATION]: bit0_mask failed. Expected 01, got %h", DO);

        // bit1_mask: Bit=001 -> Msk=02, DI=00, set -> 02
        apply_and_check(12'h0C9, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h02) $fatal(1, "FAIL [REQ_ALU_BIT_MANIPULATION]: bit1_mask failed. Expected 02, got %h", DO);

        // bit2_mask: Bit=010 -> Msk=04
        apply_and_check(12'h0CA, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h04) $fatal(1, "FAIL [REQ_ALU_BIT_MANIPULATION]: bit2_mask failed. Expected 04, got %h", DO);

        // bit3_mask: Bit=011 -> Msk=08
        apply_and_check(12'h0CB, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h08) $fatal(1, "FAIL [REQ_ALU_BIT_MANIPULATION]: bit3_mask failed. Expected 08, got %h", DO);

        // bit4_mask: Bit=100 -> Msk=10
        apply_and_check(12'h0CC, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h10) $fatal(1, "FAIL [REQ_ALU_BIT_MANIPULATION]: bit4_mask failed. Expected 10, got %h", DO);

        // bit5_mask: Bit=101 -> Msk=20
        apply_and_check(12'h0CD, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h20) $fatal(1, "FAIL [REQ_ALU_BIT_MANIPULATION]: bit5_mask failed. Expected 20, got %h", DO);

        // bit6_mask: Bit=110 -> Msk=40
        apply_and_check(12'h0CE, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h40) $fatal(1, "FAIL [REQ_ALU_BIT_MANIPULATION]: bit6_mask failed. Expected 40, got %h", DO);

        // bit7_mask: Bit=111 -> Msk=80
        apply_and_check(12'h0CF, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h80) $fatal(1, "FAIL [REQ_ALU_BIT_MANIPULATION]: bit7_mask failed. Expected 80, got %h", DO);

        // set_bit: DI=00, Set=1, Bit=010 -> U=04 (already tested above)

        // clear_bit: DI=FF, Set=0, Bit=010 -> U=FB
        apply_and_check(12'h0C2, 1'b0, 8'hFF, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'hFB) $fatal(1, "FAIL [REQ_ALU_BIT_MANIPULATION]: clear_bit failed. Expected FB, got %h", DO);

        // ============================================
        // [REQ_ALU_BIT_TEST] Tests
        // ============================================
        $display("Testing REQ_ALU_BIT_TEST");

        // test_set_bit_present: Tst=1, Set=1, DI has bit set -> g=1
        // ALU_Op: Tst=1 (bit8), Set=1 (bit3), Bit=001 (bit1), DI=02 -> g=1
        apply_and_check(12'h109, 1'b0, 8'h02, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (g !== 1'b1) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: test_set_bit_present failed. Expected g=1, got %b", g);

        // test_set_bit_absent: Tst=1, Set=1, DI does not have bit set -> g=0
        // DI=FD (bit1=0) -> g=0
        apply_and_check(12'h109, 1'b0, 8'hFD, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (g !== 1'b0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: test_set_bit_absent failed. Expected g=0, got %b", g);

        // test_clear_bit_present: Tst=1, Set=0, DI has bit clear -> g=1
        // Bit=001, DI=FD (bit1=0) -> g=1
        apply_and_check(12'h101, 1'b0, 8'hFD, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (g !== 1'b1) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: test_clear_bit_present failed. Expected g=1, got %b", g);

        // test_clear_bit_absent: Tst=1, Set=0, DI has bit set -> g=0
        // Bit=001, DI=02 (bit1=1) -> g=0
        apply_and_check(12'h101, 1'b0, 8'h02, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (g !== 1'b0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: test_clear_bit_absent failed. Expected g=0, got %b", g);

        // no_test: Tst=0 -> g=0 regardless
        apply_and_check(12'h009, 1'b0, 8'h02, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (g !== 1'b0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: no_test failed. Expected g=0, got %b", g);

        // ============================================
        // [REQ_ALU_OUTPUT_SELECTION] Tests
        // ============================================
        $display("Testing REQ_ALU_OUTPUT_SELECTION");

        // reset_active: Already tested in initial block

        // output_addition: D_Sel=00 selects X
        // Set W=00, A=KI=55, B=00, Y=00, X=55
        apply_and_check(12'h200, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // W=00
        apply_and_check(12'h000, 1'b0, 8'h00, 8'h55, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DO !== 8'h55) $fatal(1, "FAIL [REQ_ALU_OUTPUT_SELECTION]: output_addition failed. Expected 55, got %h", DO);

        // output_logical: D_Sel=01 selects V
        // Already tested in logical operations

        // output_shift: D_Sel=10 selects S
        // Already tested in shift operations

        // output_bit_manip: D_Sel=11 selects U
        // Already tested in bit manipulation

        // ============================================
        // [REQ_ALU_W_REGISTER_UPDATE] Tests
        // ============================================
        $display("Testing REQ_ALU_W_REGISTER_UPDATE");

        // reset_active: Already tested

        // write_enabled: WE_W=1, CE=1 -> W updated to DO
        // Set DO=AA via addition, WE_W=1
        apply_and_check(12'h200, 1'b0, 8'h00, 8'hAA, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (W !== 8'hAA) $fatal(1, "FAIL [REQ_ALU_W_REGISTER_UPDATE]: write_enabled failed. Expected AA, got %h", W);

        // write_disabled: WE_W=0, CE=1 -> W retains value
        // Current W=AA, apply operation with WE_W=0, DO=55
        apply_and_check(12'h000, 1'b0, 8'h00, 8'h55, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (W !== 8'hAA) $fatal(1, "FAIL [REQ_ALU_W_REGISTER_UPDATE]: write_disabled failed. Expected AA, got %h", W);

        // clock_disabled: CE=0 -> W retains value
        // Current W=AA, apply operation with CE=0, WE_W=1, DO=55
        apply_and_check(12'h200, 1'b0, 8'h00, 8'h55, 1'b0, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (W !== 8'hAA) $fatal(1, "FAIL [REQ_ALU_W_REGISTER_UPDATE]: clock_disabled failed. Expected AA, got %h", W);

        // ============================================
        // [REQ_ALU_ZERO_FLAG] Tests
        // ============================================
        $display("Testing REQ_ALU_ZERO_FLAG");

        // reset_active: Already tested

        // zero_test_zero_result: Z_Sel=1, DO=00 -> Z=1
        // Set DO=00 via addition of 00
        apply_and_check(12'h200, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // W=00
        apply_and_check(12'h020, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // Z_Sel=1, DO=00
        if (Z !== 1'b1) $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: zero_test_zero_result failed. Expected Z=1, got %b", Z);

        // zero_test_nonzero_result: Z_Sel=1, DO=01 -> Z=0
        apply_and_check(12'h020, 1'b0, 8'h00, 8'h01, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (Z !== 1'b0) $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: zero_test_nonzero_result failed. Expected Z=0, got %b", Z);

        // psw_write_enabled: Z_Sel=0, WE_PSW=1 -> Z = DO[2]
        // Set DO=04 (bit2=1) -> Z=1
        apply_and_check(12'h000, 1'b1, 8'h00, 8'h04, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (Z !== 1'b1) $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: psw_write_enabled failed. Expected Z=1, got %b", Z);

        // Set DO=03 (bit2=0) -> Z=0
        apply_and_check(12'h000, 1'b1, 8'h00, 8'h03, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (Z !== 1'b0) $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: psw_write_enabled bit2=0 failed. Expected Z=0, got %b", Z);

        // psw_write_disabled: Z_Sel=0, WE_PSW=0 -> Z retains value
        // Current Z=0, apply operation with WE_PSW=0, DO=04
        apply_and_check(12'h000, 1'b0, 8'h00, 8'h04, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (Z !== 1'b0) $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: psw_write_disabled failed. Expected Z=0, got %b", Z);

        // clock_disabled: CE=0 -> Z retains value
        // Current Z=0, apply operation with CE=0, Z_Sel=1, DO=00
        apply_and_check(12'h020, 1'b0, 8'h00, 8'h00, 1'b0, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (Z !== 1'b0) $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: clock_disabled failed. Expected Z=0, got %b", Z);

        // ============================================
        // [REQ_ALU_DIGIT_CARRY_FLAG] Tests
        // ============================================
        $display("Testing REQ_ALU_DIGIT_CARRY_FLAG");

        // reset_active: Already tested

        // digit_carry_selected: DC_Sel=1 -> DC = C3
        // Set up addition with digit carry: A=0F, B=00, C_In=1 -> C3=1
        // First set C=1
        apply_and_check(12'h200, 1'b1, 8'h01, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // C=1
        // Now DC_Sel=1 (ALU_Op[5:4]=11), D_Sel=00 (add)
        apply_and_check(12'h030, 1'b0, 8'h00, 8'h0F, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DC !== 1'b1) $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: digit_carry_selected failed. Expected DC=1, got %b", DC);

        // Test DC=0: A=00, B=00, C_In=0 -> C3=0
        apply_and_check(12'h030, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DC !== 1'b0) $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: digit_carry_selected zero failed. Expected DC=0, got %b", DC);

        // psw_write_enabled: DC_Sel=0, WE_PSW=1 -> DC = DO[1]
        // Set DO=02 (bit1=1) -> DC=1
        apply_and_check(12'h000, 1'b1, 8'h00, 8'h02, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DC !== 1'b1) $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: psw_write_enabled failed. Expected DC=1, got %b", DC);

        // Set DO=01 (bit1=0) -> DC=0
        apply_and_check(12'h000, 1'b1, 8'h00, 8'h01, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DC !== 1'b0) $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: psw_write_enabled bit1=0 failed. Expected DC=0, got %b", DC);

        // psw_write_disabled: DC_Sel=0, WE_PSW=0 -> DC retains value
        // Current DC=0, apply operation with WE_PSW=0, DO=02
        apply_and_check(12'h000, 1'b0, 8'h00, 8'h02, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DC !== 1'b0) $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: psw_write_disabled failed. Expected DC=0, got %b", DC);

        // clock_disabled: CE=0 -> DC retains value
        apply_and_check(12'h030, 1'b0, 8'h00, 8'h0F, 1'b0, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (DC !== 1'b0) $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: clock_disabled failed. Expected DC=0, got %b", DC);

        // ============================================
        // [REQ_ALU_CARRY_FLAG] Tests
        // ============================================
        $display("Testing REQ_ALU_CARRY_FLAG");

        // reset_active: Already tested

        // carry_from_addition: C_Sel=1, D_Sel=00 -> C = C7
        // Set up addition with carry: A=F0, B=10, Y=10, C_In=0 -> C7=1
        // Set W=10
        apply_and_check(12'h200, 1'b0, 8'h00, 8'h10, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // W=10
        // C_Sel=1 (ALU_Op[5:4]=11), D_Sel=00
        apply_and_check(12'h030, 1'b0, 8'h00, 8'hF0, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (C !== 1'b1) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: carry_from_addition failed. Expected C=1, got %b", C);

        // Test C7=0: A=00, B=00 -> C7=0
        apply_and_check(12'h030, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (C !== 1'b0) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: carry_from_addition zero failed. Expected C=0, got %b", C);

        // psw_write_enabled: C_Sel=0, WE_PSW=1 -> C = DO[0]
        // Set DO=01 (bit0=1) -> C=1
        apply_and_check(12'h000, 1'b1, 8'h00, 8'h01, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (C !== 1'b1) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: psw_write_enabled failed. Expected C=1, got %b", C);

        // Set DO=02 (bit0=0) -> C=0
        apply_and_check(12'h000, 1'b1, 8'h00, 8'h02, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (C !== 1'b0) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: psw_write_enabled bit0=0 failed. Expected C=0, got %b", C);

        // psw_write_disabled: C_Sel=0, WE_PSW=0 -> C retains value
        // Current C=0, apply operation with WE_PSW=0, DO=01
        apply_and_check(12'h000, 1'b0, 8'h00, 8'h01, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (C !== 1'b0) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: psw_write_disabled failed. Expected C=0, got %b", C);

        // clock_disabled: CE=0 -> C retains value
        apply_and_check(12'h030, 1'b0, 8'h00, 8'hF0, 1'b0, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (C !== 1'b0) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: clock_disabled failed. Expected C=0, got %b", C);

        // carry_from_shift_right: C_Sel=1, D_Sel=10 (shift), S_Dir=0 (right) -> C = A[0]
        // S_Dir = ALU_Op[3]. For shift right, S_Sel=10 (ALU_Op[1:0]=10)
        // Need C_Sel=1 (ALU_Op[5:4]=11), D_Sel=10 (ALU_Op[7:6]=10)
        // ALU_Op = {A_Sel, B_Sel, WE_W, Tst, D_Sel, Z_Sel/DC_Sel/C_Sel, B_Inv/Set, Bit}
        // A_Sel=0 (KI), B_Sel=0 (W), WE_W=0, Tst=0, D_Sel=10, C_Sel=11, S_Dir=0, S_Sel=10
        // ALU_Op = 12'h0B2: bits [11]=0, [10]=0, [9]=0, [8]=0, [7:6]=10, [5:4]=11, [3]=0, [2:0]=010
        // A=KI=01 (bit0=1) -> C=1
        apply_and_check(12'h0B2, 1'b0, 8'h00, 8'h01, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (C !== 1'b1) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: carry_from_shift_right failed. Expected C=1, got %b", C);

        // A=KI=02 (bit0=0) -> C=0
        apply_and_check(12'h0B2, 1'b0, 8'h00, 8'h02, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (C !== 1'b0) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: carry_from_shift_right zero failed. Expected C=0, got %b", C);

        // carry_from_shift_left: C_Sel=1, D_Sel=10 (shift), S_Dir=1 (left) -> C = A[7]
        // ALU_Op = 12'h0BB: S_Dir=1 (bit3=1), S_Sel=11 (bits[1:0]=11)
        // A=KI=80 (bit7=1) -> C=1
        apply_and_check(12'h0BB, 1'b0, 8'h00, 8'h80, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (C !== 1'b1) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: carry_from_shift_left failed. Expected C=1, got %b", C);

        // A=KI=7F (bit7=0) -> C=0
        apply_and_check(12'h0BB, 1'b0, 8'h00, 8'h7F, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (C !== 1'b0) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: carry_from_shift_left zero failed. Expected C=0, got %b", C);

        // ============================================
        // Additional corner cases
        // ============================================
        $display("Testing additional corner cases");

        // Test W register update with CE=0 and WE_W=1 (should not update)
        apply_and_check(12'h200, 1'b0, 8'h00, 8'hFF, 1'b0, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (W !== exp_W) $fatal(1, "FAIL [REQ_ALU_W_REGISTER_UPDATE]: CE=0 WE_W=1 should not update W. Expected %h, got %h", exp_W, W);

        // Test all flags with CE=0 (should retain)
        apply_and_check(12'h030, 1'b1, 8'h00, 8'h0F, 1'b0, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (Z !== exp_Z) $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: CE=0 should retain Z");
        if (DC !== exp_DC) $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: CE=0 should retain DC");
        if (C !== exp_C) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: CE=0 should retain C");

        // Test B_Inv with addition
        // Set W=05, B_Inv=1 -> Y=FA, A=05, C_In=0 -> X=FF, C3=0, C7=0
        apply_and_check(12'h200, 1'b0, 8'h00, 8'h05, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // W=05
        apply_and_check(12'h010, 1'b0, 8'h00, 8'h05, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // B_Inv=1, A=05, Y=FA -> X=FF
        if (DO !== 8'hFF) $fatal(1, "FAIL [REQ_ALU_ADDITION]: B_Inv addition failed. Expected FF, got %h", DO);

        // Test B_Sel=1 (zero) with B_Inv=1 -> Y=FF
        apply_and_check(12'h810, 1'b0, 8'h00, 8'h01, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1); // B=0, B_Inv=1 -> Y=FF, A=01 -> X=00, C7=1
        if (DO !== 8'h00) $fatal(1, "FAIL [REQ_ALU_ADDITION]: B_Sel=1 B_Inv=1 addition failed. Expected 00, got %h", DO);

        // Test Z_Tst with non-zero DO
        apply_and_check(12'h000, 1'b0, 8'h00, 8'h01, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (Z_Tst !== 1'b0) $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: Z_Tst should be 0 for non-zero DO. Got %b", Z_Tst);

        // Test Z_Tst with zero DO
        apply_and_check(12'h000, 1'b0, 8'h00, 8'h00, 1'b1, exp_W, exp_C, exp_Z, exp_DC, 1'b1);
        if (Z_Tst !== 1'b1) $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: Z_Tst should be 1 for zero DO. Got %b", Z_Tst);

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
