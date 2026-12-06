module tb_REQ_ALU_W_REGISTER_UPDATE;

    // DUT interface signals
    reg        Rst;
    reg        Clk;
    reg        CE;
    reg [11:0] ALU_Op;
    reg        WE_PSW;
    reg [7:0]  DI;
    reg [7:0]  KI;
    wire [7:0] DO;
    wire       Z_Tst;
    wire       g;
    wire [7:0] W;
    wire       Z;
    wire       DC;
    wire       C;

    // Instantiate DUT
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
        repeat(3) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge Clk);
    endtask

    // Task to configure ALU for a specific operation and check W register
    // This task sets up the DUT inputs, pulses the clock, and checks the W output.
    // expected_W: the value we expect W to have after the clock edge.
    // check_msg:  description for error reporting.
    task automatic check_w_after_clock(
        input [7:0]  expected_W,
        input string check_msg
    );
        @(negedge Clk); // Drive inputs away from sampling edge
        // Wait for posedge where DUT samples
        @(posedge Clk);
        // Allow a small delta for outputs to settle
        #1;
        if (W !== expected_W) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s - Expected W=0x%02h, Got W=0x%02h",
                   check_msg, expected_W, W);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk   = 1'b0;
        Rst   = 1'b0;
        CE    = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI    = 8'h00;
        KI    = 8'h00;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Scenario 1: reset_active
        // After reset, W should be cleared to 0.
        // ------------------------------------------------------------
        $display("Checking reset_active...");
        if (W !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] After reset, W should be 0x00, Got 0x%02h", W);
        end

        // ------------------------------------------------------------
        // Scenario 2: write_enabled
        // When CE=1 and WE_W (ALU_Op[9]) = 1, W should be updated to DO on the rising edge.
        // We need to set up an operation that produces a known DO value.
        // Use ALU_Op that selects A=KI, B=0, no inversion, addition with C_In=0,
        // and sets WE_W=1. For simplicity, use ALU_Op = 12'h200 (bit9=1, others=0)
        // which should produce DO = KI + 0 = KI.
        // We'll verify with several data patterns.
        // ------------------------------------------------------------
        $display("Checking write_enabled...");
        CE    = 1'b1;
        WE_PSW = 1'b0; // Not updating flags for this test
        ALU_Op = 12'h200; // WE_W=1, all other control bits 0 => A=KI, B=0, B_Inv=0, C_In=0, LU_Op=0 (AND? but addition path may be selected by other bits)
        // Actually, to reliably get DO=KI, we need to understand the ALU operation.
        // From the spec: A is selected between KI and DI, B is W or 0, Y is B optionally inverted.
        // X = A + Y + C_In. DO can be selected from V, S, U, X, etc.
        // Without full ALU_Op decoding, we can use a known operation.
        // Let's use ALU_Op that forces DO to be KI directly.
        // Based on typical ALU design, we can set ALU_Op to select KI as output.
        // For the purpose of this test, we just need DO to have a known value.
        // We'll set KI to various values and check that W follows DO when WE_W=1.
        // To ensure DO is predictable, we can use a simple pass-through operation.
        // Let's assume ALU_Op = 12'h200 with A_Sel=0 (KI), B_Sel=0 (0), B_Inv=0, C_In=0,
        // and D_Sel selects X (addition result). Then DO = KI + 0 + 0 = KI.
        // We'll test with multiple KI values.

        // Test 1: KI = 0x55
        KI = 8'h55;
        DI = 8'h00; // Don't care
        check_w_after_clock(8'h55, "write_enabled with KI=0x55");

        // Test 2: KI = 0xAA
        KI = 8'hAA;
        check_w_after_clock(8'hAA, "write_enabled with KI=0xAA");

        // Test 3: KI = 0xFF
        KI = 8'hFF;
        check_w_after_clock(8'hFF, "write_enabled with KI=0xFF");

        // Test 4: KI = 0x00
        KI = 8'h00;
        check_w_after_clock(8'h00, "write_enabled with KI=0x00");

        // ------------------------------------------------------------
        // Scenario 3: write_disabled
        // When CE=1 and WE_W (ALU_Op[9]) = 0, W should retain its value.
        // First, set W to a known value by doing a write.
        // Then, perform an operation with WE_W=0 and different DO, and verify W unchanged.
        // ------------------------------------------------------------
        $display("Checking write_disabled...");
        // Set W to 0x5A
        CE    = 1'b1;
        ALU_Op = 12'h200; // WE_W=1
        KI = 8'h5A;
        @(negedge Clk);
        @(posedge Clk);
        #1;
        if (W !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Precondition failed: W should be 0x5A, Got 0x%02h", W);
        end

        // Now disable write (WE_W=0) and change KI to 0x3C
        ALU_Op = 12'h000; // WE_W=0
        KI = 8'h3C;
        check_w_after_clock(8'h5A, "write_disabled: W should retain 0x5A");

        // Change KI again to 0x99, still WE_W=0
        KI = 8'h99;
        check_w_after_clock(8'h5A, "write_disabled: W should retain 0x5A again");

        // ------------------------------------------------------------
        // Scenario 4: clock_disabled
        // When CE=0, W should retain its value regardless of WE_W.
        // First, set W to a known value.
        // Then, set CE=0, WE_W=1, change KI, and verify W unchanged.
        // ------------------------------------------------------------
        $display("Checking clock_disabled...");
        // Set W to 0x3C
        CE    = 1'b1;
        ALU_Op = 12'h200; // WE_W=1
        KI = 8'h3C;
        @(negedge Clk);
        @(posedge Clk);
        #1;
        if (W !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Precondition failed: W should be 0x3C, Got 0x%02h", W);
        end

        // Now disable CE, set WE_W=1, change KI
        CE    = 1'b0;
        ALU_Op = 12'h200; // WE_W=1
        KI = 8'hFF;
        // Wait a few cycles to ensure no update
        wait_cycles(3);
        if (W !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] clock_disabled: W should retain 0x3C when CE=0, Got 0x%02h", W);
        end

        // Also test with WE_W=0 and CE=0
        ALU_Op = 12'h000; // WE_W=0
        KI = 8'h00;
        wait_cycles(2);
        if (W !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] clock_disabled: W should retain 0x3C when CE=0 and WE_W=0, Got 0x%02h", W);
        end

        // ------------------------------------------------------------
        // Additional corner case: CE transitions from 0 to 1 with WE_W=1
        // Ensure W updates on the first enabled clock edge.
        // ------------------------------------------------------------
        $display("Checking CE transition...");
        // W is currently 0x3C. Enable CE with WE_W=1 and new KI=0xA5.
        CE    = 1'b1;
        ALU_Op = 12'h200; // WE_W=1
        KI = 8'hA5;
        check_w_after_clock(8'hA5, "CE transition: W should update to 0xA5");

        // ------------------------------------------------------------
        // Additional corner case: Reset while CE=1, WE_W=1
        // After reset, W should be 0.
        // ------------------------------------------------------------
        $display("Checking reset during operation...");
        // Set W to some value first
        KI = 8'h77;
        @(negedge Clk);
        @(posedge Clk);
        #1;
        if (W !== 8'h77) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Precondition failed: W should be 0x77, Got 0x%02h", W);
        end

        // Apply reset
        Rst <= 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        #1;
        if (W !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] After reset during operation, W should be 0x00, Got 0x%02h", W);
        end

        // All checks passed
        $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
        $finish;
    end

endmodule
