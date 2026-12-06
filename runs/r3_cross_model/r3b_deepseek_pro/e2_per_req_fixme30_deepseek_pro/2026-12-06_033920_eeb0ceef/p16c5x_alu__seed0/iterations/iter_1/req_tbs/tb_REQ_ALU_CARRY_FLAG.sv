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

    // Helper task: apply reset and verify C is cleared
    task automatic apply_reset();
        Rst = 1;
        CE  = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI  = 8'h00;
        KI  = 8'h00;
        @(posedge Clk);
        // After reset, C must be 0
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
    endtask

    // Task: test reset_active
    task automatic test_reset_active();
        $display("Running: test_reset_active");
        apply_reset();
        $display("PASS: test_reset_active");
    endtask

    // Task: test carry from addition (C_Sel=1, addition mode)
    // ALU_Op encoding assumptions (derived from specification):
    // [11]: WE_W
    // [10]: C_Sel
    // [9:8]: LU_Op (00=pass/ADD, 01=AND, 10=OR, 11=XOR)
    // [7]: A_Sel (0=KI, 1=DI)
    // [6]: B_Sel (0=W, 1=0)
    // [5]: B_Inv
    // [4]: C_In
    // [3:0]: other controls (Bit, S_Sel, S_Dir, etc.)
    // For ADD with C_Sel=1: WE_W=0, C_Sel=1, LU_Op=00, A_Sel=0, B_Sel=0, B_Inv=0, C_In=0
    // ALU_Op = 12'b0100_0000_0000 = 12'h400
    // For load W (WE_W=1, pass KI): ALU_Op = 12'b1000_0000_0000 = 12'h800
    task automatic test_carry_from_addition();
        reg [8:0] sum;
        $display("Running: test_carry_from_addition");

        // Ensure reset is released and CE is enabled
        Rst = 0;
        CE  = 1;
        WE_PSW = 0;

        // Load W with 0x80
        ALU_Op = 12'h800; // WE_W=1, pass KI to W
        KI = 8'h80;
        @(posedge Clk);
        if (W !== 8'h80) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to load W register. Expected 0x80, got %h", W);
        end

        // Perform addition: 0x80 + 0x80 = 0x100, C7=1
        ALU_Op = 12'h400; // ADD, C_Sel=1
        KI = 8'h80;
        @(posedge Clk);
        expected_C = 1'b1;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry from addition (C7=1) not set. Expected %b, got %b", expected_C, C);
        end

        // Load W with 0x40
        ALU_Op = 12'h800;
        KI = 8'h40;
        @(posedge Clk);
        if (W !== 8'h40) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to load W register. Expected 0x40, got %h", W);
        end

        // Perform addition: 0x40 + 0x40 = 0x80, C7=0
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

        // Load W with 0xFF
        ALU_Op = 12'h800; // WE_W=1
        KI = 8'hFF;
        @(posedge Clk);
        if (W !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to load W register. Expected 0xFF, got %h", W);
        end

        // Perform AND with C_Sel=0, WE_PSW=1
        // AND: LU_Op=01, C_Sel=0, WE_W=0 => 12'b0010_0000_0000 = 12'h200
        ALU_Op = 12'h200;
        WE_PSW = 1;
        KI = 8'h01; // DO = 0x01 & 0xFF = 0x01, DO[0]=1
        @(posedge Clk);
        expected_C = 1'b1;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write enabled: C did not load DO[0]=1. Expected %b, got %b", expected_C, C);
        end

        // Change KI to get DO[0]=0
        KI = 8'hFE; // DO = 0xFE & 0xFF = 0xFE, DO[0]=0
        @(posedge Clk);
        expected_C = 1'b0;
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

        // Disable WE_PSW, change DO, C should hold
        WE_PSW = 0;
        KI = 8'hFE; // DO would be 0xFE, but C should not change
        @(posedge Clk);
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write disabled: C did not hold. Expected %b, got %b", expected_C, C);
        end

        // Set C=0 using PSW write
        WE_PSW = 1;
        KI = 8'hFE; // DO=0xFE, C=0
        @(posedge Clk);
        expected_C = 1'b0;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to set C to 0 for hold test. Expected %b, got %b", expected_C, C);
        end

        // Disable WE_PSW, change DO, C should hold 0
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

        // Set C=1 using PSW write with CE=1
        CE = 1;
        ALU_Op = 12'h800; // Load W
        KI = 8'hFF;
        @(posedge Clk);
        ALU_Op = 12'h200; // AND
        WE_PSW = 1;
        KI = 8'h01; // DO=0x01
        @(posedge Clk);
        expected_C = 1'b1;
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to set C=1 for clock disable test. Expected %b, got %b", expected_C, C);
        end

        // Disable CE, try to change C via addition (C_Sel=1)
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h400; // ADD, C_Sel=1
        KI = 8'h40; // W=0xFF, sum=0x13F, C7=1, but CE=0 so C should hold
        @(posedge Clk);
        if (C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Clock disabled: C did not hold. Expected %b, got %b", expected_C, C);
        end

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
    // Shift right encoding: S_Sel=1, S_Dir=0, C_Sel=1, A_Sel=0 (KI)
    // Assume ALU_Op[9] = S_Sel, ALU_Op[8] = S_Dir
    // ALU_Op = 12'b0110_0000_0000 = 12'h600
    task automatic test_carry_from_shift_right();
        $display("Running: test_carry_from_shift_right");
        Rst = 0;
        CE = 1;
        WE_PSW = 0;

        // Shift right, C_Sel=1
        ALU_Op = 12'h600;
        KI = 8'h55; // A[0] = 1
        @(posedge Clk);
        expected_C = 1'b1;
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
    // Shift left encoding: S_Sel=1, S_Dir=1, C_Sel=1, A_Sel=0 (KI)
    // ALU_Op = 12'b0111_0000_0000 = 12'h700
    task automatic test_carry_from_shift_left();
        $display("Running: test_carry_from_shift_left");
        Rst = 0;
        CE = 1;
        WE_PSW = 0;

        // Shift left, C_Sel=1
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

        // Apply reset at time 0 to ensure C is initialized
        Rst = 1;
        @(posedge Clk);
        // Check C is cleared by reset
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
