module tb_REQ_ALU_OUTPUT_SELECTION;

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
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] %s: expected DO=0x%02h, got 0x%02h", msg, expected, DO);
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
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] DO changed combinationally before clock edge");
        end
        @(posedge Clk);
        @(negedge Clk);
        // After clock, DO should update to 0x55
        check_do(8'h55, "output_addition: DO should update to 0x55 after clock edge");

        // All checks passed
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        $finish;
    end

endmodule
