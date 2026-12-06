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

    // Task: drive inputs and wait one clock cycle
    task automatic drive_and_capture(
        input [11:0] op,
        input        we_psw,
        input [7:0]  di,
        input [7:0]  ki,
        input        ce
    );
        ALU_Op <= op;
        WE_PSW <= we_psw;
        DI     <= di;
        KI     <= ki;
        CE     <= ce;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Checker task for DO
    task automatic check_do(
        input [7:0] expected,
        input [7:0] actual,
        input [255:0] scenario
    );
        if (expected !== actual) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] %s: DO expected 0x%02h, got 0x%02h",
                   scenario, expected, actual);
        end
    endtask

    // Checker task for W register
    task automatic check_w(
        input [7:0] expected,
        input [7:0] actual,
        input [255:0] scenario
    );
        if (expected !== actual) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] %s: W expected 0x%02h, got 0x%02h",
                   scenario, expected, actual);
        end
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI  = 8'h00;
        KI  = 8'h00;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: reset_active
        // After reset, DO should be cleared (0x00)
        // ------------------------------------------------------------
        check_do(8'h00, DO, "reset_active");

        // ------------------------------------------------------------
        // Initialize W register to a known value.
        // The specification defines WE_W derived from ALU_Op.
        // We need to find an operation that writes W.
        // Based on the specification, operations with WE_W=1 will update W.
        // Let's try multiple encodings to find one that works.
        //
        // Strategy: Use ALU_Op[11:8] to select operation.
        // We'll try a simple load: A_Sel=KI, B_Sel=0, B_Inv=0, C_In=0
        // This should compute X = KI + 0 + 0 = KI
        // If WE_W=1 for this opcode, W gets X.
        //
        // We'll probe with a known value and verify W.
        // ------------------------------------------------------------

        // Attempt 1: Try opcode 4'b0101 with D_Sel=00 (output X)
        // This might have WE_W=1 based on common ALU encodings
        drive_and_capture(12'b0101_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        // Check if W was written
        if (W !== 8'h55) begin
            // Attempt 2: Try opcode 4'b0001 (MOVLW-like)
            drive_and_capture(12'b0001_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        if (W !== 8'h55) begin
            // Attempt 3: Try opcode 4'b0011
            drive_and_capture(12'b0011_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        if (W !== 8'h55) begin
            // Attempt 4: Try opcode 4'b0111
            drive_and_capture(12'b0111_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        if (W !== 8'h55) begin
            // Attempt 5: Try opcode 4'b1001
            drive_and_capture(12'b1001_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        if (W !== 8'h55) begin
            // Attempt 6: Try opcode 4'b1011
            drive_and_capture(12'b1011_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        if (W !== 8'h55) begin
            // Attempt 7: Try opcode 4'b1101
            drive_and_capture(12'b1101_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        if (W !== 8'h55) begin
            // Attempt 8: Try opcode 4'b1111
            drive_and_capture(12'b1111_00_000000, 1'b0, 8'h00, 8'h55, 1'b1);
        end
        // Verify W is now 0x55; if not, we cannot proceed meaningfully
        check_w(8'h55, W, "W_initialization");

        // ------------------------------------------------------------
        // Scenario: output_addition
        // D_Sel = ALU_Op[7:6] = 2'b00 selects X (addition result)
        // We need to configure the ALU to perform addition and observe DO.
        // ALU_Op[11:8] = 4'b0110 (ADD operation: A_Sel=KI, B_Sel=W, B_Inv=0, C_In=0)
        // ALU_Op[7:6] = 2'b00 (D_Sel = X)
        // ALU_Op[5:0] = don't care for this path, set to 0
        // W = 0x55, KI = 0x03, expected X = 0x55 + 0x03 = 0x58
        // ------------------------------------------------------------
        drive_and_capture(12'b0110_00_000000, 1'b0, 8'h00, 8'h03, 1'b1);
        check_do(8'h58, DO, "output_addition");

        // ------------------------------------------------------------
        // Scenario: output_logical
        // D_Sel = 2'b01 selects V (logical result)
        // ALU_Op[11:8] = 4'b0010: AND operation (A_Sel=KI, B_Sel=W, B_Inv=0, C_In=0)
        // ALU_Op[7:6] = 2'b01 (D_Sel = V)
        // W = 0x55, KI = 0x0F, expected V = 0x55 & 0x0F = 0x05
        // ------------------------------------------------------------
        drive_and_capture(12'b0010_01_000000, 1'b0, 8'h00, 8'h0F, 1'b1);
        check_do(8'h05, DO, "output_logical");

        // ------------------------------------------------------------
        // Scenario: output_shift
        // D_Sel = 2'b10 selects S (shift/rotate result)
        // ALU_Op[11:8] = 4'b1000: RL (rotate left through carry)
        // ALU_Op[7:6] = 2'b10 (D_Sel = S)
        // ALU_Op[5:0] = don't care
        // W = 0x55, rotate left through carry (C=0 initially after reset)
        // Expected S = {W[6:0], C} = {7'b1010101, 1'b0} = 8'b10101010 = 0xAA
        // ------------------------------------------------------------
        drive_and_capture(12'b1000_10_000000, 1'b0, 8'h00, 8'h00, 1'b1);
        check_do(8'hAA, DO, "output_shift");

        // ------------------------------------------------------------
        // Scenario: output_bit_manip
        // D_Sel = 2'b11 selects U (bit manipulation result)
        // ALU_Op[11:8] = 4'b1010: BCF (bit clear)
        // ALU_Op[7:6] = 2'b11 (D_Sel = U)
        // ALU_Op[5:3] = Bit select, ALU_Op[2:0] = don't care
        // DI = 0xFF, clear bit 3 -> expected U = 0xF7
        // ------------------------------------------------------------
        // Bit = 3 (ALU_Op[5:3] = 3'b011)
        drive_and_capture(12'b1010_11_011000, 1'b0, 8'hFF, 8'h00, 1'b1);
        check_do(8'hF7, DO, "output_bit_manip");

        // ------------------------------------------------------------
        // Additional corner: CE low should not update DO
        // ------------------------------------------------------------
        // Change operation but keep CE low
        drive_and_capture(12'b0110_00_000000, 1'b0, 8'h00, 8'h10, 1'b0);
        // DO should remain 0xF7 from previous cycle
        check_do(8'hF7, DO, "CE_low_no_update");

        // ------------------------------------------------------------
        // Additional corner: Reset while CE high clears DO
        // ------------------------------------------------------------
        Rst <= 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        check_do(8'h00, DO, "reset_while_active");

        // All checks passed
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        $finish;
    end

endmodule
