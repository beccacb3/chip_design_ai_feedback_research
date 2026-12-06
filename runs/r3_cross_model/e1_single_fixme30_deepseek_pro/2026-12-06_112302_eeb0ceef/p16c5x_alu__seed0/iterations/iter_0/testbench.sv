module tb_P16C5x_ALU;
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

    // Clock generation
    always #5 Clk = ~Clk;

    // Expected state tracking
    logic [7:0] exp_W;
    logic [7:0] exp_DO;
    logic       exp_Z;
    logic       exp_DC;
    logic       exp_C;
    logic       exp_g;
    logic       exp_Z_Tst;

    // Helper function: compute expected ALU result
    function automatic void compute_expected(
        input [11:0] op,
        input [7:0]  di,
        input [7:0]  ki,
        input [7:0]  w_reg,
        input        c_flag,
        input        dc_flag,
        input        z_flag,
        output [7:0] do_val,
        output [7:0] w_val,
        output       z_out,
        output       dc_out,
        output       c_out,
        output       g_out,
        output       z_tst_out
    );
        // Decode ALU_Op fields
        // ALU_Op[11:10] = D_Sel
        // ALU_Op[9:8]   = S_Sel
        // ALU_Op[7:6]   = LU_Op
        // ALU_Op[5]     = B_Inv
        // ALU_Op[4]     = A_Sel
        // ALU_Op[3]     = B_Sel
        // ALU_Op[2:0]   = Bit
        logic [1:0] D_Sel  = op[11:10];
        logic [1:0] S_Sel  = op[9:8];
        logic [1:0] LU_Op  = op[7:6];
        logic       B_Inv  = op[5];
        logic       A_Sel  = op[4];
        logic       B_Sel  = op[3];
        logic [2:0] Bit    = op[2:0];

        // Operand selection
        logic [7:0] A = A_Sel ? di : ki;
        logic [7:0] B = B_Sel ? w_reg : 8'h00;
        logic [7:0] Y = B_Inv ? ~B : B;

        // Carry-in for addition
        logic C_In;
        // C_In is 1 when B_Inv=1 and C=1 (subtraction with borrow inverted)
        // Actually from RTL: C_In = B_Inv & C
        C_In = B_Inv & c_flag;

        // Addition
        logic [8:0] add_result;
        add_result = {1'b0, A} + {1'b0, Y} + {8'b0, C_In};
        logic [7:0] X = add_result[7:0];
        logic C7 = add_result[8];
        logic C3 = (A[3:0] + Y[3:0] + C_In) > 4'hF;

        // Logical operations
        logic [7:0] V;
        case (LU_Op)
            2'b00: V = A & Y;
            2'b01: V = A | Y;
            2'b10: V = A ^ Y;
            2'b11: V = ~Y;
        endcase

        // Shift/mask operations
        logic [7:0] S;
        logic S_Dir = op[7]; // shift direction: 0=left, 1=right
        logic [7:0] Msk;
        Msk = 8'h01 << Bit;
        case (S_Sel)
            2'b00: S = {Y[6:0], 1'b0};           // shift left
            2'b01: S = {1'b0, Y[7:1]};           // shift right
            2'b10: S = Y | Msk;                   // set bit
            2'b11: S = Y & ~Msk;                  // clear bit
        endcase

        // Bit test
        logic T;
        T = di[Bit];

        // U: bit set/reset on DI
        logic [7:0] U;
        U = (S_Sel == 2'b10) ? (di | Msk) : (di & ~Msk);

        // DO selection
        case (D_Sel)
            2'b00: do_val = X;
            2'b01: do_val = V;
            2'b10: do_val = S;
            2'b11: do_val = U;
        endcase

        // W update
        logic WE_W;
        WE_W = (op[11:10] != 2'b11); // W is written when D_Sel != 3
        w_val = WE_W ? do_val : w_reg;

        // Flag selection
        logic Z_Sel  = op[9];
        logic DC_Sel = op[8];
        logic C_Sel  = op[7];

        // Z flag
        logic Z_int;
        if (Z_Sel)
            Z_int = (do_val == 8'h00);
        else
            Z_int = z_flag;

        // DC flag
        logic DC_int;
        if (DC_Sel)
            DC_int = C3;
        else
            DC_int = dc_flag;

        // C flag
        logic C_int;
        if (C_Sel)
            C_int = C7;
        else
            C_int = c_flag;

        // Apply WE_PSW
        z_out  = WE_PSW ? Z_int  : z_flag;
        dc_out = WE_PSW ? DC_int : dc_flag;
        c_out  = WE_PSW ? C_int  : c_flag;

        // g output
        g_out = T;

        // Z_Tst
        z_tst_out = (do_val == 8'h00);
    endfunction

    // Task to apply stimulus and check results
    task automatic apply_and_check(
        input [11:0] op,
        input [7:0]  di,
        input [7:0]  ki,
        input        we_psw,
        input        ce
    );
        logic [7:0] exp_do, exp_w;
        logic       exp_z, exp_dc, exp_c, exp_g, exp_zt;

        // Set inputs
        ALU_Op  = op;
        DI      = di;
        KI      = ki;
        WE_PSW  = we_psw;
        CE      = ce;

        // Compute expected values before clock edge
        compute_expected(op, di, ki, exp_W, exp_C, exp_DC, exp_Z,
                         exp_do, exp_w, exp_z, exp_dc, exp_c, exp_g, exp_zt);

        // Wait for clock edge
        @(posedge Clk);
        #1; // small delay to allow outputs to settle

        // Update expected state
        if (ce) begin
            exp_W  = exp_w;
            exp_DO = exp_do;
        end
        if (we_psw) begin
            exp_Z  = exp_z;
            exp_DC = exp_dc;
            exp_C  = exp_c;
        end

        // Check outputs
        if (DO !== exp_DO)
            $fatal(1, "FAIL: DO mismatch. Expected %h, got %h", exp_DO, DO);
        if (W !== exp_W)
            $fatal(1, "FAIL: W mismatch. Expected %h, got %h", exp_W, W);
        if (Z !== exp_Z)
            $fatal(1, "FAIL: Z mismatch. Expected %b, got %b", exp_Z, Z);
        if (DC !== exp_DC)
            $fatal(1, "FAIL: DC mismatch. Expected %b, got %b", exp_DC, DC);
        if (C !== exp_C)
            $fatal(1, "FAIL: C mismatch. Expected %b, got %b", exp_C, C);
        if (g !== exp_g)
            $fatal(1, "FAIL: g mismatch. Expected %b, got %b", exp_g, g);
        if (Z_Tst !== exp_zt)
            $fatal(1, "FAIL: Z_Tst mismatch. Expected %b, got %b", exp_zt, Z_Tst);
    endtask

    // Task to apply reset
    task automatic apply_reset();
        Rst = 1;
        CE   = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;
        @(posedge Clk);
        #1;
        Rst = 0;
        // After reset, W, DO, Z, DC, C should be 0
        exp_W  = 8'h00;
        exp_DO = 8'h00;
        exp_Z  = 1'b0;
        exp_DC = 1'b0;
        exp_C  = 1'b0;
        @(posedge Clk);
        #1;
        if (W !== 8'h00)
            $fatal(1, "FAIL: W not reset to 0");
        if (DO !== 8'h00)
            $fatal(1, "FAIL: DO not reset to 0");
        if (Z !== 1'b0)
            $fatal(1, "FAIL: Z not reset to 0");
        if (DC !== 1'b0)
            $fatal(1, "FAIL: DC not reset to 0");
        if (C !== 1'b0)
            $fatal(1, "FAIL: C not reset to 0");
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Rst = 0;
        CE   = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;
        exp_W  = 8'h00;
        exp_DO = 8'h00;
        exp_Z  = 1'b0;
        exp_DC = 1'b0;
        exp_C  = 1'b0;

        // Apply reset
        apply_reset();

        // Test 1: Addition without carry (A_Sel=0, B_Sel=1, B_Inv=0)
        // D_Sel=00 (X), S_Sel=00, LU_Op=00, Bit=000
        // ALU_Op = {D_Sel[1:0], S_Sel[1:0], LU_Op[1:0], B_Inv, A_Sel, B_Sel, Bit[2:0]}
        // 00_00_00_0_0_1_000 = 12'h008
        apply_and_check(12'h008, 8'h00, 8'h55, 1'b1, 1'b1); // 0x55 + W(0) = 0x55, C=0, DC=0, Z=0
        apply_and_check(12'h008, 8'h00, 8'hAB, 1'b1, 1'b1); // 0xAB + W(0x55) = 0x00, C=1, DC=1, Z=1
        apply_and_check(12'h008, 8'h00, 8'h01, 1'b1, 1'b1); // 0x01 + W(0x00) = 0x01, C=0, DC=0, Z=0

        // Test 2: Addition with A_Sel=1 (DI as operand)
        // 00_00_00_0_1_1_000 = 12'h018
        apply_and_check(12'h018, 8'h10, 8'h00, 1'b1, 1'b1); // DI(0x10) + W(0x01) = 0x11

        // Test 3: Subtraction (B_Inv=1, C=1 gives borrow inverted)
        // First set C=1
        // Use addition to set C: 0xFF + 0x01 = 0x00, C=1
        apply_and_check(12'h008, 8'h00, 8'hFF, 1'b1, 1'b1); // W=0x11, KI=0xFF => 0x10, C=1
        // Now subtract: B_Inv=1, A=KI, B=W
        // 00_00_00_1_0_1_000 = 12'h028
        apply_and_check(12'h028, 8'h00, 8'h20, 1'b1, 1'b1); // 0x20 + ~W(0x10) + 1 = 0x20 - 0x10 = 0x10

        // Test 4: Logical operations
        // Set W to known value
        apply_and_check(12'h008, 8'h00, 8'h0F, 1'b1, 1'b1); // W=0x0F
        // AND: D_Sel=01 (V), LU_Op=00 (AND)
        // 01_00_00_0_0_1_000 = 12'h408
        apply_and_check(12'h408, 8'h00, 8'hF0, 1'b1, 1'b1); // 0xF0 & 0x0F = 0x00, Z=1
        // OR: LU_Op=01
        // 01_00_01_0_0_1_000 = 12'h448
        apply_and_check(12'h448, 8'h00, 8'hF0, 1'b1, 1'b1); // 0xF0 | 0x00 = 0xF0
        // XOR: LU_Op=10
        // 01_00_10_0_0_1_000 = 12'h488
        apply_and_check(12'h488, 8'h00, 8'hFF, 1'b1, 1'b1); // 0xFF ^ 0xF0 = 0x0F
        // NOT: LU_Op=11 (NOT of Y, Y=B when B_Inv=0)
        // 01_00_11_0_0_1_000 = 12'h4C8
        apply_and_check(12'h4C8, 8'h00, 8'h00, 1'b1, 1'b1); // ~W(0x0F) = 0xF0

        // Test 5: Shift operations
        // Set W to 0x55
        apply_and_check(12'h008, 8'h00, 8'h55, 1'b1, 1'b1);
        // Shift left: D_Sel=10 (S), S_Sel=00 (shift left)
        // 10_00_00_0_0_1_000 = 12'h808
        apply_and_check(12'h808, 8'h00, 8'h00, 1'b1, 1'b1); // W(0x55) << 1 = 0xAA
        // Shift right: S_Sel=01
        // 10_01_00_0_0_1_000 = 12'h848
        apply_and_check(12'h848, 8'h00, 8'h00, 1'b1, 1'b1); // W(0xAA) >> 1 = 0x55

        // Test 6: Bit set/clear
        // Set bit: S_Sel=10, Bit=3
        // 10_10_00_0_0_1_011 = 12'hA8B
        apply_and_check(12'hA8B, 8'h00, 8'h00, 1'b1, 1'b1); // W(0x55) | (1<<3) = 0x5D
        // Clear bit: S_Sel=11, Bit=0
        // 10_11_00_0_0_1_000 = 12'hAC8
        apply_and_check(12'hAC8, 8'h00, 8'h00, 1'b1, 1'b1); // W(0x5D) & ~(1<<0) = 0x5C

        // Test 7: U operations (bit set/reset on DI)
        // D_Sel=11 (U), S_Sel=10 (set bit), Bit=2
        // 11_10_00_0_0_1_010 = 12'hE8A
        apply_and_check(12'hE8A, 8'h0F, 8'h00, 1'b1, 1'b1); // DI(0x0F) | (1<<2) = 0x0F
        // D_Sel=11, S_Sel=11 (clear bit), Bit=1
        // 11_11_00_0_0_1_001 = 12'hEC9
        apply_and_check(12'hEC9, 8'hFF, 8'h00, 1'b1, 1'b1); // DI(0xFF) & ~(1<<1) = 0xFD

        // Test 8: g output (bit test)
        // g is T = DI[Bit], independent of D_Sel
        // Use any operation, check g
        ALU_Op = 12'h008; // addition, Bit=0
        DI = 8'h01;
        KI = 8'h00;
        WE_PSW = 1;
        CE = 1;
        @(posedge Clk);
        #1;
        if (g !== 1'b1)
            $fatal(1, "FAIL: g should be 1 for DI[0]=1");
        DI = 8'hFE;
        @(posedge Clk);
        #1;
        if (g !== 1'b0)
            $fatal(1, "FAIL: g should be 0 for DI[0]=0");

        // Test 9: WE_PSW control
        // Set known flags
        apply_reset();
        // Perform operation that sets Z, DC, C
        apply_and_check(12'h008, 8'h00, 8'h00, 1'b1, 1'b1); // 0+0=0, Z=1, DC=0, C=0
        // Now perform operation with WE_PSW=0, flags should not change
        apply_and_check(12'h008, 8'h00, 8'hFF, 1'b0, 1'b1); // 0xFF+0=0xFF, but WE_PSW=0
        if (Z !== 1'b1 || DC !== 1'b0 || C !== 1'b0)
            $fatal(1, "FAIL: Flags changed when WE_PSW=0");

        // Test 10: CE control
        // Set W to known value
        apply_and_check(12'h008, 8'h00, 8'hAA, 1'b1, 1'b1); // W=0xAA
        // Try to change W with CE=0
        apply_and_check(12'h008, 8'h00, 8'h55, 1'b1, 1'b0); // CE=0, W should remain 0xAA
        if (W !== 8'hAA)
            $fatal(1, "FAIL: W changed when CE=0");

        // Test 11: Corner cases for addition
        apply_reset();
        // 0xFF + 0x01 = 0x00, C=1, DC=1, Z=1
        apply_and_check(12'h008, 8'h00, 8'hFF, 1'b1, 1'b1); // W=0xFF
        apply_and_check(12'h008, 8'h00, 8'h01, 1'b1, 1'b1); // 0x01 + 0xFF = 0x00
        if (C !== 1'b1 || DC !== 1'b1 || Z !== 1'b1)
            $fatal(1, "FAIL: 0xFF+0x01 flags incorrect");

        // Test 12: DC flag for lower nibble carry
        apply_reset();
        // 0x0F + 0x01 = 0x10, DC=1, C=0
        apply_and_check(12'h008, 8'h00, 8'h0F, 1'b1, 1'b1); // W=0x0F
        apply_and_check(12'h008, 8'h00, 8'h01, 1'b1, 1'b1); // 0x01+0x0F=0x10
        if (DC !== 1'b1 || C !== 1'b0)
            $fatal(1, "FAIL: DC flag incorrect for lower nibble carry");

        // Test 13: Z_Tst output
        apply_reset();
        apply_and_check(12'h008, 8'h00, 8'h00, 1'b1, 1'b1); // DO=0, Z_Tst=1
        if (Z_Tst !== 1'b1)
            $fatal(1, "FAIL: Z_Tst should be 1 when DO=0");
        apply_and_check(12'h008, 8'h00, 8'h01, 1'b1, 1'b1); // DO=1, Z_Tst=0
        if (Z_Tst !== 1'b0)
            $fatal(1, "FAIL: Z_Tst should be 0 when DO!=0");

        // Test 14: All LU_Op combinations
        apply_reset();
        // Set W=0xAA, KI=0x55
        apply_and_check(12'h008, 8'h00, 8'hAA, 1'b1, 1'b1); // W=0xAA
        // AND: 0x55 & 0xAA = 0x00
        apply_and_check(12'h408, 8'h00, 8'h55, 1'b1, 1'b1);
        if (DO !== 8'h00)
            $fatal(1, "FAIL: AND operation incorrect");
        // OR: 0x55 | 0x00 = 0x55
        apply_and_check(12'h448, 8'h00, 8'h55, 1'b1, 1'b1);
        if (DO !== 8'h55)
            $fatal(1, "FAIL: OR operation incorrect");
        // XOR: 0x55 ^ 0x55 = 0x00
        apply_and_check(12'h488, 8'h00, 8'h55, 1'b1, 1'b1);
        if (DO !== 8'h00)
            $fatal(1, "FAIL: XOR operation incorrect");
        // NOT: ~0x00 = 0xFF
        apply_and_check(12'h4C8, 8'h00, 8'h00, 1'b1, 1'b1);
        if (DO !== 8'hFF)
            $fatal(1, "FAIL: NOT operation incorrect");

        // Test 15: B_Sel=0 (B=0)
        apply_reset();
        // B_Sel=0, A=KI, B=0
        // 00_00_00_0_0_0_000 = 12'h000
        apply_and_check(12'h000, 8'h00, 8'h55, 1'b1, 1'b1); // 0x55 + 0 = 0x55
        if (DO !== 8'h55)
            $fatal(1, "FAIL: B_Sel=0 addition incorrect");

        // Test 16: A_Sel=1, B_Sel=0
        // 00_00_00_0_1_0_000 = 12'h010
        apply_and_check(12'h010, 8'hAA, 8'h00, 1'b1, 1'b1); // DI(0xAA) + 0 = 0xAA
        if (DO !== 8'hAA)
            $fatal(1, "FAIL: A_Sel=1, B_Sel=0 incorrect");

        // Test 17: Shift with B_Inv=1
        apply_reset();
        apply_and_check(12'h008, 8'h00, 8'h55, 1'b1, 1'b1); // W=0x55
        // Shift left with B_Inv=1: Y = ~W = 0xAA, shift left = 0x54
        // 10_00_00_1_0_1_000 = 12'h828
        apply_and_check(12'h828, 8'h00, 8'h00, 1'b1, 1'b1);
        if (DO !== 8'h54)
            $fatal(1, "FAIL: Shift left with B_Inv=1 incorrect");

        // Test 18: Bit manipulation on DI with U output
        apply_reset();
        // D_Sel=11, S_Sel=10, Bit=7, DI=0x00 => U=0x80
        // 11_10_00_0_0_0_111 = 12'hE07
        apply_and_check(12'hE07, 8'h00, 8'h00, 1'b1, 1'b1);
        if (DO !== 8'h80)
            $fatal(1, "FAIL: Bit set on DI incorrect");
        // D_Sel=11, S_Sel=11, Bit=7, DI=0xFF => U=0x7F
        // 11_11_00_0_0_0_111 = 12'hE47
        apply_and_check(12'hE47, 8'hFF, 8'h00, 1'b1, 1'b1);
        if (DO !== 8'h7F)
            $fatal(1, "FAIL: Bit clear on DI incorrect");

        // Test 19: W write enable (WE_W) when D_Sel=11
        // D_Sel=11 should not write to W
        apply_reset();
        apply_and_check(12'h008, 8'h00, 8'hAA, 1'b1, 1'b1); // W=0xAA
        // D_Sel=11, should not change W
        apply_and_check(12'hE07, 8'h00, 8'h00, 1'b1, 1'b1); // U operation, W should remain 0xAA
        if (W !== 8'hAA)
            $fatal(1, "FAIL: W written when D_Sel=11");

        // Test 20: Flag selection sources
        apply_reset();
        // Z_Sel=0, DC_Sel=0, C_Sel=0: flags should retain previous values
        // Set flags first
        apply_and_check(12'h008, 8'h00, 8'hFF, 1'b1, 1'b1); // W=0xFF
        apply_and_check(12'h008, 8'h00, 8'h01, 1'b1, 1'b1); // 0x01+0xFF=0x00, C=1, DC=1, Z=1
        // Now operation with Z_Sel=0, DC_Sel=0, C_Sel=0
        // ALU_Op[9]=0, [8]=0, [7]=0
        // 00_00_00_0_0_1_000 = 12'h008 (but this has Z_Sel=0, DC_Sel=0, C_Sel=0? Let's check)
        // Actually from spec: Z_Sel=op[9], DC_Sel=op[8], C_Sel=op[7]
        // For 12'h008: op[9]=0, op[8]=0, op[7]=0
        // So flags should not be updated from ALU result
        // But WE_PSW=1 still, so flags should retain? Actually if Z_Sel=0, Z_int = z_flag (old Z)
        // So Z should remain 1
        apply_and_check(12'h008, 8'h00, 8'h55, 1'b1, 1'b1); // 0x55+0x00=0x55, but Z_Sel=0
        if (Z !== 1'b1)
            $fatal(1, "FAIL: Z flag changed when Z_Sel=0");

        // Test 21: Subtraction with borrow
        apply_reset();
        // Set W=0x10, C=1
        apply_and_check(12'h008, 8'h00, 8'h10, 1'b1, 1'b1); // W=0x10
        apply_and_check(12'h008, 8'h00, 8xF0, 1'b1, 1'b1); // 0xF0+0x10=0x00, C=1
        // Now subtract: B_Inv=1, A=KI, B=W
        // 0x20 + ~0x00 + 1 = 0x20 - 0x00 = 0x20, C=1 (no borrow)
        apply_and_check(12'h028, 8'h00, 8'h20, 1'b1, 1'b1);
        if (DO !== 8'h20 || C !== 1'b1)
            $fatal(1, "FAIL: Subtraction with borrow incorrect");

        // Test 22: All Bit values for g
        for (int i = 0; i < 8; i++) begin
            DI = 8'h01 << i;
            ALU_Op = {2'b00, 2'b00, 2'b00, 1'b0, 1'b0, 1'b1, i[2:0]};
            WE_PSW = 1;
            CE = 1;
            @(posedge Clk);
            #1;
            if (g !== 1'b1)
                $fatal(1, "FAIL: g should be 1 for DI[%0d]=1", i);
            DI = ~(8'h01 << i);
            @(posedge Clk);
            #1;
            if (g !== 1'b0)
                $fatal(1, "FAIL: g should be 0 for DI[%0d]=0", i);
        end

        // Test 23: All Bit values for bit set/clear
        apply_reset();
        for (int i = 0; i < 8; i++) begin
            // Set bit
            ALU_Op = {2'b10, 2'b10, 2'b00, 1'b0, 1'b0, 1'b1, i[2:0]};
            DI = 8'h00;
            KI = 8'h00;
            WE_PSW = 1;
            CE = 1;
            @(posedge Clk);
            #1;
            if (DO !== (8'h01 << i))
                $fatal(1, "FAIL: Bit set incorrect for bit %0d", i);
            // Clear bit
            ALU_Op = {2'b10, 2'b11, 2'b00, 1'b0, 1'b0, 1'b1, i[2:0]};
            @(posedge Clk);
            #1;
            if (DO !== 8'h00)
                $fatal(1, "FAIL: Bit clear incorrect for bit %0d", i);
        end

        // Test 24: Shift left with carry out (bit 7)
        apply_reset();
        apply_and_check(12'h008, 8'h00, 8'h80, 1'b1, 1'b1); // W=0x80
        // Shift left: 0x80 << 1 = 0x00, but we need to check if carry is affected
        // D_Sel=10, S_Sel=00
        apply_and_check(12'h808, 8'h00, 8'h00, 1'b1, 1'b1);
        if (DO !== 8'h00)
            $fatal(1, "FAIL: Shift left of 0x80 should be 0x00");

        // Test 25: Shift right with LSB
        apply_reset();
        apply_and_check(12'h008, 8'h00, 8'h01, 1'b1, 1'b1); // W=0x01
        // Shift right: 0x01 >> 1 = 0x00
        apply_and_check(12'h848, 8'h00, 8'h00, 1'b1, 1'b1);
        if (DO !== 8'h00)
            $fatal(1, "FAIL: Shift right of 0x01 should be 0x00");

        // Test 26: NOT with B_Inv=1 (double inversion)
        apply_reset();
        apply_and_check(12'h008, 8'h00, 8'h55, 1'b1, 1'b1); // W=0x55
        // NOT with B_Inv=1: Y = ~W = 0xAA, V = ~Y = 0x55
        // D_Sel=01, LU_Op=11, B_Inv=1
        // 01_00_11_1_0_1_000 = 12'h4E8
        apply_and_check(12'h4E8, 8'h00, 8'h00, 1'b1, 1'b1);
        if (DO !== 8'h55)
            $fatal(1, "FAIL: NOT with B_Inv=1 should give original value");

        // Test 27: Random operations with full flag tracking
        apply_reset();
        // Sequence of operations to stress flag updates
        apply_and_check(12'h008, 8'h00, 8'hFF, 1'b1, 1'b1); // W=0xFF
        apply_and_check(12'h008, 8'h00, 8'h01, 1'b1, 1'b1); // 0x01+0xFF=0x00, C=1, DC=1, Z=1
        apply_and_check(12'h028, 8'h00, 8'h01, 1'b1, 1'b1); // 0x01 - 0x00 = 0x01, C=1, DC=1, Z=0
        apply_and_check(12'h408, 8'h00, 8'h00, 1'b1, 1'b1); // AND with 0 => 0, Z=1
        if (Z !== 1'b1)
            $fatal(1, "FAIL: Z flag not set after AND with 0");

        // Test 28: WE_PSW=0 with flag-affecting operation
        apply_reset();
        apply_and_check(12'h008, 8'h00, 8'h01, 1'b1, 1'b1); // W=0x01, Z=0
        // Operation that would set Z=1, but WE_PSW=0
        apply_and_check(12'h008, 8'h00, 8'hFF, 1'b0, 1'b1); // 0xFF+0x01=0x00, but WE_PSW=0
        if (Z !== 1'b0)
            $fatal(1, "FAIL: Z flag changed when WE_PSW=0");

        // Test 29: CE=0 with W-affecting operation
        apply_reset();
        apply_and_check(12'h008, 8'h00, 8'h55, 1'b1, 1'b1); // W=0x55
        apply_and_check(12'h008, 8'h00, 8'hAA, 1'b1, 1'b0); // CE=0, W should stay 0x55
        if (W !== 8'h55)
            $fatal(1, "FAIL: W changed when CE=0");

        // Test 30: DO update with CE=0
        apply_reset();
        apply_and_check(12'h008, 8'h00, 8'h55, 1'b1, 1'b1); // DO=0x55
        apply_and_check(12'h008, 8'h00, 8'hAA, 1'b1, 1'b0); // CE=0, DO should stay 0x55
        if (DO !== 8'h55)
            $fatal(1, "FAIL: DO changed when CE=0");

        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
