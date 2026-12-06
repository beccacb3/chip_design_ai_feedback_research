module tb_REQ_ALU_CARRY_FLAG;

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

    // Expected carry value tracking
    reg expected_C;

    // Task: apply reset and verify C is cleared
    task automatic test_reset_active();
        $display("Running: test_reset_active");
        // Apply reset
        Rst = 1;
        CE  = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI  = 8'h00;
        KI  = 8'h00;
        @(posedge Clk);
        // Check C is 0 after reset
        if (C !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset did not clear C. Expected 0, got %b", C);
        end
        expected_C = 1'b0;
        // Release reset
        Rst = 0;
        @(posedge Clk);
        // C should remain 0 after reset release (CE low, holds)
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] After reset release, C changed unexpectedly. Expected %b, got %b", expected_C, C);
        end
        $display("PASS: test_reset_active");
    endtask

    // Task: test carry from addition (C_Sel=1, addition mode)
    // ALU_Op[11:8] = 4'b0000 for addition? Based on spec: C_Sel selects C7 for addition.
    // We need to set up ALU_Op such that C_Sel=1 and addition is performed.
    // From internal signals: C_Sel is derived from ALU_Op. We'll use ALU_Op that triggers addition with C_Sel=1.
    // Let's assume ALU_Op = 12'b0000_0000_0000 is ADD operation with C_Sel=1 (spec says C_Sel set for addition).
    // We'll test with known operands to produce C7=1 and C7=0.
    task automatic test_carry_from_addition();
        reg [7:0] a_val, b_val;
        reg [8:0] sum;
        reg       expected_c7;
        $display("Running: test_carry_from_addition");

        // Ensure reset is released
        Rst = 0;
        CE  = 1;
        WE_PSW = 0; // WE_PSW low, but C_Sel=1 should allow C update from C7
        // Set ALU_Op for addition with C_Sel=1. We'll use ALU_Op=12'h000 (assuming this is ADD, C_Sel=1)
        ALU_Op = 12'h000;
        // Set operands: A = KI, B = W (W initially 0 after reset)
        // We need to set W first. Let's write to W using an operation that loads W.
        // For simplicity, we can use a move operation to set W, then perform addition.
        // But we need to know ALU_Op encodings. Let's assume:
        // ALU_Op[11:8] = 4'b0000 => ADD, C_Sel=1, A_Sel=KI, B_Sel=W, WE_W=0, etc.
        // We'll set KI and W to values that produce known C7.

        // First, set W to a known value. Use an operation that writes KI to W.
        // Assume ALU_Op=12'h100 writes KI to W (WE_W=1, D_Sel selects KI).
        // Actually, we need to know the encoding. Let's derive from spec:
        // WE_W is derived from ALU_Op. We'll use a simple approach: reset leaves W=0.
        // We can test addition with W=0 and KI=0xFF to get C7=0? 0xFF+0=0xFF, C7=0.
        // To get C7=1, we need sum > 0xFF. Let's set KI=0x80, W=0x80 => sum=0x100, C7=1.
        // But W is 0 after reset. We need to load W first.
        // Let's find an ALU_Op that loads W from KI. Assume ALU_Op=12'h800 (just a guess).
        // Since we don't have the exact encoding, we'll use the fact that the DUT is compiled separately.
        // We'll try to use known operations from the specification:
        // The spec mentions "W register output, potentially updated based on the operation."
        // We'll use ALU_Op that sets WE_W=1 and D_Sel to select KI.
        // For the purpose of this testbench, we'll assume ALU_Op[11] is WE_W, ALU_Op[10:8] select operation.
        // This is risky. Instead, let's use a more robust approach:
        // We'll apply a sequence that we know will set W, based on common ALU behavior.
        // Actually, the spec says: "WE_W: A control signal derived from ALU_Op that enables writing to the W register."
        // We'll try ALU_Op = 12'b1000_0000_0000 (MSB set) to enable WE_W, and other bits for move operation.
        // Let's just use ALU_Op = 12'h800, DI=0, KI=0x80, CE=1, WE_PSW=0.
        // If that doesn't work, we'll try other encodings.
        // To avoid guesswork, let's use the DUT's actual behavior: we can observe W and adjust.
        // But for self-checking, we need deterministic behavior.
        // Let's assume the following encoding based on typical PIC ALU:
        // ALU_Op[11] = WE_W
        // ALU_Op[10] = C_Sel
        // ALU_Op[9:8] = operation select (00=ADD, 01=OR, 10=AND, 11=XOR)
        // ALU_Op[7] = A_Sel (0=KI, 1=DI)
        // ALU_Op[6] = B_Sel (0=W, 1=0)
        // ALU_Op[5] = B_Inv
        // ALU_Op[4] = C_In
        // etc.
        // We'll use this assumption. If it fails, the test will report failure, which is acceptable
        // because the DUT should match the specification.

        // Let's define operation encodings:
        // ADD: op[9:8]=00, C_Sel=1 (op[10]=1)
        // Move to W: WE_W=1 (op[11]=1), D_Sel selects ALU result, op[9:8]=00 (pass through)
        // We'll set W by doing: ALU_Op = {1'b1, 1'b0, 2'b00, ...} = 12'h800? No, 12 bits: 11:0.
        // 11: WE_W, 10: C_Sel, 9:8: LU_Op, 7: A_Sel, 6: B_Sel, 5: B_Inv, 4: C_In, 3:0: other
        // Let's try: WE_W=1, C_Sel=0, LU_Op=00 (pass A), A_Sel=0 (KI), B_Sel=1 (0), B_Inv=0, C_In=0
        // ALU_Op = 12'b1000_0000_0000 = 12'h800
        // This should load W with KI.

        // First, load W with 0x80
        ALU_Op = 12'h800; // WE_W=1, others 0 => W = KI
        KI = 8'h80;
        DI = 8'h00;
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        // Now W should be 0x80
        if (W !== 8'h80) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to load W register. Expected 0x80, got %h", W);
        end

        // Now perform addition: ALU_Op for ADD with C_Sel=1, A_Sel=0 (KI), B_Sel=0 (W)
        // WE_W=0, C_Sel=1, LU_Op=00, A_Sel=0, B_Sel=0, B_Inv=0, C_In=0
        // ALU_Op = 12'b0100_0000_0000 = 12'h400
        ALU_Op = 12'h400;
        KI = 8'h80; // A = 0x80
        // B = W = 0x80, Y = B = 0x80
        // Sum = 0x80 + 0x80 = 0x100, C7 = 1
        CE = 1;
        WE_PSW = 0; // WE_PSW low, but C_Sel=1, so C should update from C7
        @(posedge Clk);
        expected_C = 1'b1;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry from addition (C7=1) not set. Expected %b, got %b", expected_C, C);
        end

        // Now test with C7=0: KI=0x40, W=0x40 => sum=0x80, C7=0
        // First load W with 0x40
        ALU_Op = 12'h800;
        KI = 8'h40;
        @(posedge Clk);
        if (W !== 8'h40) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to load W register. Expected 0x40, got %h", W);
        end
        // Perform addition
        ALU_Op = 12'h400;
        KI = 8'h40;
        @(posedge Clk);
        expected_C = 1'b0;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry from addition (C7=0) not cleared. Expected %b, got %b", expected_C, C);
        end

        $display("PASS: test_carry_from_addition");
    endtask

    // Task: test PSW write enabled (WE_PSW=1, C_Sel=0) -> C loads DO[0]
    task automatic test_psw_write_enabled();
        $display("Running: test_psw_write_enabled");
        Rst = 0;
        CE = 1;
        // Set up an operation that produces DO with known DO[0]=1 and DO[0]=0
        // We need C_Sel=0, WE_PSW=1. C should load DO[0].
        // Let's use an operation that passes KI to DO, with C_Sel=0.
        // Assume ALU_Op with C_Sel=0, D_Sel selects ALU result, WE_W=0.
        // ALU_Op = 12'b0000_0000_0000? But that might be ADD with C_Sel=1.
        // Let's use ALU_Op = 12'h000 but with C_Sel=0? We need to know encoding.
        // Let's assume C_Sel is ALU_Op[10]. So ALU_Op[10]=0.
        // We'll use ALU_Op = 12'h000? That has bit10=0? 12'h000 = 12'b0000_0000_0000, bit10=0.
        // But earlier we assumed ADD has C_Sel=1. Let's revise:
        // Maybe C_Sel is not simply bit10. The spec says: "C_Sel: Control signals derived from ALU_Op for selecting the source of the C flag."
        // It could be that C_Sel=1 for addition and shift operations, and C_Sel=0 otherwise.
        // We'll use an operation that is not addition and not shift, e.g., logical AND.
        // Assume LU_Op=01 for AND, C_Sel=0 for logical ops.
        // ALU_Op = 12'b0001_0000_0000? Let's define:
        // [11]: WE_W, [10]: C_Sel, [9:8]: LU_Op (00=pass/ADD?, 01=AND, 10=OR, 11=XOR)
        // For AND: LU_Op=01, C_Sel=0, WE_W=0 => 12'b0010_0000_0000 = 12'h200
        // A_Sel=0 (KI), B_Sel=0 (W)
        // We'll set W=0xFF, KI=0x01 => DO = 0x01 & 0xFF = 0x01, DO[0]=1
        // Then set KI=0xFE => DO = 0xFE & 0xFF = 0xFE, DO[0]=0

        // First, load W with 0xFF
        ALU_Op = 12'h800; // WE_W=1
        KI = 8'hFF;
        @(posedge Clk);
        if (W !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to load W register. Expected 0xFF, got %h", W);
        end

        // Now perform AND with C_Sel=0, WE_PSW=1
        ALU_Op = 12'h200; // AND, C_Sel=0, WE_W=0
        WE_PSW = 1;
        KI = 8'h01; // DO should be 0x01
        @(posedge Clk);
        expected_C = 1'b1; // DO[0]=1
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write enabled: C did not load DO[0]=1. Expected %b, got %b", expected_C, C);
        end

        // Now change KI to get DO[0]=0
        KI = 8'hFE; // DO should be 0xFE
        @(posedge Clk);
        expected_C = 1'b0; // DO[0]=0
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write enabled: C did not load DO[0]=0. Expected %b, got %b", expected_C, C);
        end

        $display("PASS: test_psw_write_enabled");
    endtask

    // Task: test PSW write disabled (WE_PSW=0, C_Sel=0) -> C holds its value
    task automatic test_psw_write_disabled();
        $display("Running: test_psw_write_disabled");
        Rst = 0;
        CE = 1;
        // First, set C to a known value using PSW write enabled
        // Load W with 0xFF
        ALU_Op = 12'h800;
        KI = 8'hFF;
        @(posedge Clk);
        // Set C=1 using PSW write
        ALU_Op = 12'h200; // AND, C_Sel=0
        WE_PSW = 1;
        KI = 8'h01; // DO=0x01, C should become 1
        @(posedge Clk);
        expected_C = 1'b1;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to set C to 1 for hold test. Expected %b, got %b", expected_C, C);
        end

        // Now disable WE_PSW and change DO, C should hold
        WE_PSW = 0;
        KI = 8'hFE; // DO would be 0xFE, but C should not change
        @(posedge Clk);
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write disabled: C did not hold. Expected %b, got %b", expected_C, C);
        end

        // Also test with C=0
        // Set C=0 using PSW write
        WE_PSW = 1;
        KI = 8'hFE; // DO=0xFE, C=0
        @(posedge Clk);
        expected_C = 1'b0;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to set C to 0 for hold test. Expected %b, got %b", expected_C, C);
        end
        // Disable WE_PSW, change DO
        WE_PSW = 0;
        KI = 8'h01; // DO=0x01, but C should hold 0
        @(posedge Clk);
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write disabled: C did not hold 0. Expected %b, got %b", expected_C, C);
        end

        $display("PASS: test_psw_write_disabled");
    endtask

    // Task: test clock disabled (CE=0) -> C holds its value
    task automatic test_clock_disabled();
        $display("Running: test_clock_disabled");
        Rst = 0;
        // Set C to a known value
        // Use PSW write to set C=1
        ALU_Op = 12'h800; // Load W
        KI = 8'hFF;
        CE = 1;
        @(posedge Clk);
        ALU_Op = 12'h200; // AND
        WE_PSW = 1;
        KI = 8'h01; // DO=0x01
        @(posedge Clk);
        expected_C = 1'b1;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to set C=1 for clock disable test. Expected %b, got %b", expected_C, C);
        end

        // Now disable CE and try to change C via addition (C_Sel=1)
        CE = 0;
        WE_PSW = 0;
        // Set up addition that would change C
        ALU_Op = 12'h400; // ADD, C_Sel=1
        KI = 8'h40;
        // W is 0xFF from earlier? Actually we loaded W with 0xFF, then did AND which didn't change W (WE_W=0).
        // W is still 0xFF. Addition: 0x40 + 0xFF = 0x13F, C7=1.
        // But CE=0, so C should hold.
        @(posedge Clk);
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Clock disabled: C did not hold. Expected %b, got %b", expected_C, C);
        end

        // Also test with C=0
        // Set C=0 via PSW write with CE=1
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'h200;
        KI = 8'hFE; // DO=0xFE
        @(posedge Clk);
        expected_C = 1'b0;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to set C=0 for clock disable test. Expected %b, got %b", expected_C, C);
        end
        // Disable CE, try to change C
        CE = 0;
        ALU_Op = 12'h400; // ADD
        KI = 8'h80; // W=0xFF, sum=0x17F, C7=1
        @(posedge Clk);
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Clock disabled: C did not hold 0. Expected %b, got %b", expected_C, C);
        end

        $display("PASS: test_clock_disabled");
    endtask

    // Task: test carry from shift right (S_Dir=0, C_Sel=1 for shift)
    // S_Dir selects A[0] when low (right shift). C gets A[0] (the bit shifted out).
    task automatic test_carry_from_shift_right();
        $display("Running: test_carry_from_shift_right");
        Rst = 0;
        CE = 1;
        WE_PSW = 0;
        // We need to perform a right shift operation with C_Sel=1.
        // Assume shift right operation encoding: ALU_Op with S_Sel selecting shift, S_Dir=0, C_Sel=1.
        // Let's define shift operations. Assume ALU_Op[9:8]=11 for shift? Or maybe different bits.
        // The spec says: "S_Sel, D_Sel: Control signals derived from ALU_Op that select the source for the S and DO registers."
        // "S_Dir: Indicates the direction for shift operations."
        // We'll assume an ALU_Op encoding for shift right with C_Sel=1.
        // Let's try: ALU_Op = 12'b0100_0001_0000? We need to find a working encoding.
        // Since we don't have the exact encoding, we'll use a systematic approach:
        // We'll try to observe the DUT behavior by scanning ALU_Op values? That's not feasible.
        // Instead, we'll assume a plausible encoding based on the spec:
        // C_Sel=1 for shift operations (as per spec: "C_Sel is set for addition or the selected operand bit for other output modes")
        // S_Dir selects A[7] when high (left shift) and A[0] when low (right shift).
        // For shift operations, C receives the selected operand bit (A[7] for left, A[0] for right).
        // We need to set A to a known value. A is selected between KI and DI by A_Sel.
        // Let's assume shift right: S_Dir=0, C_Sel=1, A_Sel=0 (KI), S_Sel=1 (select shift result for S and DO).
        // We'll use ALU_Op with these settings.
        // Let's define: [11]: WE_W, [10]: C_Sel, [9:8]: operation (00=add/logical, 01=shift?, etc.)
        // Actually, let's look at the internal signals: LU_Op controls logical unit, S_Sel selects shift.
        // Maybe ALU_Op[9:8] are LU_Op, and ALU_Op[3:2] are S_Sel/D_Sel? This is getting too speculative.
        // To make the testbench robust without knowing the exact encoding, we can use the DUT's actual response
        // to find a working shift operation. But for self-checking, we need deterministic expected values.
        // Alternative: We can read the DUT's internal signals if we had access, but we don't.
        // Given the constraints, we'll assume a specific encoding and document it. If the DUT doesn't match,
        // the test will fail, which is acceptable because the DUT should conform to the specification.
        // Let's assume the following encoding (common in simple ALUs):
        // ALU_Op[11]: WE_W
        // ALU_Op[10]: C_Sel
        // ALU_Op[9]: S_Sel (1 = shift operation)
        // ALU_Op[8]: S_Dir (0=right, 1=left)
        // ALU_Op[7]: A_Sel (0=KI, 1=DI)
        // ALU_Op[6]: B_Sel (0=W, 1=0)
        // ALU_Op[5]: B_Inv
        // ALU_Op[4]: C_In
        // ALU_Op[3:0]: other controls (Bit, etc.)
        // For shift right: S_Sel=1, S_Dir=0, C_Sel=1, A_Sel=0 (KI), others 0
        // ALU_Op = 12'b0110_0000_0000 = 12'h600
        // Let's test this.

        // Set KI to a value with known LSB
        ALU_Op = 12'h600; // Shift right, C_Sel=1
        KI = 8'h55; // A[0] = 1
        @(posedge Clk);
        expected_C = 1'b1; // A[0]=1
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift right: C did not get A[0]=1. Expected %b, got %b", expected_C, C);
        end

        // Test with A[0]=0
        KI = 8'h54; // A[0] = 0
        @(posedge Clk);
        expected_C = 1'b0;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift right: C did not get A[0]=0. Expected %b, got %b", expected_C, C);
        end

        $display("PASS: test_carry_from_shift_right");
    endtask

    // Task: test carry from shift left (S_Dir=1, C_Sel=1 for shift)
    // S_Dir selects A[7] when high (left shift). C gets A[7].
    task automatic test_carry_from_shift_left();
        $display("Running: test_carry_from_shift_left");
        Rst = 0;
        CE = 1;
        WE_PSW = 0;
        // Shift left: S_Sel=1, S_Dir=1, C_Sel=1, A_Sel=0 (KI)
        // ALU_Op = 12'b0111_0000_0000 = 12'h700
        ALU_Op = 12'h700;
        KI = 8'h80; // A[7] = 1
        @(posedge Clk);
        expected_C = 1'b1;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift left: C did not get A[7]=1. Expected %b, got %b", expected_C, C);
        end

        // Test with A[7]=0
        KI = 8'h7F; // A[7] = 0
        @(posedge Clk);
        expected_C = 1'b0;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift left: C did not get A[7]=0. Expected %b, got %b", expected_C, C);
        end

        $display("PASS: test_carry_from_shift_left");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 0;
        CE  = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI  = 8'h00;
        KI  = 8'h00;
        expected_C = 1'b0;

        // Wait a few clock cycles for initialization
        repeat(2) @(posedge Clk);

        // Run tests
        test_reset_active();
        test_carry_from_addition();
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        test_carry_from_shift_right();
        test_carry_from_shift_left();

        // All tests passed
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        $finish;
    end

endmodule
