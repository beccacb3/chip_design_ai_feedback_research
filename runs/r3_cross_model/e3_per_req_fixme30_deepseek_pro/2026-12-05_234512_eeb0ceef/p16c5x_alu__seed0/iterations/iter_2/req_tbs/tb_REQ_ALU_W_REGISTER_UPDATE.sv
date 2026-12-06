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

    // Task to apply reset and verify W is cleared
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
        #1;
        if (W !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] After reset, W should be 0x00, Got 0x%02h", W);
        end
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge Clk);
    endtask

    // Task to perform a write to W and verify W == DO after the clock edge.
    // This task does NOT predict DO; it captures DO from the DUT and checks
    // that W matches it when WE_W=1 and CE=1.
    // It returns the captured DO value for use in retention tests.
    task automatic verified_write(
        input  [11:0] alu_op,
        input  [7:0]  di_val,
        input  [7:0]  ki_val,
        input         we_psw_val,
        output [7:0]  captured_do
    );
        reg [7:0] do_sampled;
        // Drive inputs on negedge to avoid races
        @(negedge Clk);
        CE     <= 1'b1;
        ALU_Op <= alu_op;
        DI     <= di_val;
        KI     <= ki_val;
        WE_PSW <= we_psw_val;
        @(posedge Clk);
        #1;
        do_sampled = DO;
        if (W !== do_sampled) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Write failed: W=0x%02h does not match DO=0x%02h (ALU_Op=0x%03h)",
                   W, do_sampled, alu_op);
        end
        captured_do = do_sampled;
    endtask

    // Task to attempt a write with WE_W=1 and verify it succeeds.
    // Tries multiple ALU_Op encodings to find one that produces a
    // predictable DO (we just need any write to work for retention tests).
    // Returns the W value after the successful write.
    task automatic write_any_value(
        input  [7:0]  di_val,
        input  [7:0]  ki_val,
        output [7:0]  w_value
    );
        reg [7:0] captured;
        integer   i;
        reg [11:0] test_ops [];
        reg        success;

        // Build a list of ALU_Op encodings to try.
        // We try various combinations of bits that might select different
        // data paths. The key requirement: WE_W (bit 9) must be 1.
        // We try different A_Sel, B_Sel, B_Inv, C_In, D_Sel, LU_Op, S_Sel
        // to find a path that produces a non-X DO.
        test_ops = new [16];
        // Try various encodings with WE_W=1 (bit 9)
        // Encoding guesses (bits are hypothetical):
        // [11:10] unused, [9]=WE_W, [8]=A_Sel, [7:6]=D_Sel, [5:4]=S_Sel,
        // [3:2]=LU_Op, [1]=B_Inv, [0]=C_In
        test_ops[0]  = 12'h200;  // WE_W=1, A_Sel=0(KI), D_Sel=00(X), others 0
        test_ops[1]  = 12'h300;  // WE_W=1, A_Sel=1(DI), D_Sel=00(X), others 0
        test_ops[2]  = 12'h240;  // WE_W=1, A_Sel=0(KI), D_Sel=01(V), LU_Op=00(AND), others 0
        test_ops[3]  = 12'h340;  // WE_W=1, A_Sel=1(DI), D_Sel=01(V), LU_Op=00(AND), others 0
        test_ops[4]  = 12'h242;  // WE_W=1, A_Sel=0(KI), D_Sel=01(V), LU_Op=00(AND), B_Inv=1
        test_ops[5]  = 12'h342;  // WE_W=1, A_Sel=1(DI), D_Sel=01(V), LU_Op=00(AND), B_Inv=1
        test_ops[6]  = 12'h280;  // WE_W=1, A_Sel=0(KI), D_Sel=10(S), others 0
        test_ops[7]  = 12'h380;  // WE_W=1, A_Sel=1(DI), D_Sel=10(S), others 0
        test_ops[8]  = 12'h2C0;  // WE_W=1, A_Sel=0(KI), D_Sel=11(U), others 0
        test_ops[9]  = 12'h3C0;  // WE_W=1, A_Sel=1(DI), D_Sel=11(U), others 0
        test_ops[10] = 12'h201;  // WE_W=1, A_Sel=0(KI), D_Sel=00(X), C_In=1
        test_ops[11] = 12'h301;  // WE_W=1, A_Sel=1(DI), D_Sel=00(X), C_In=1
        test_ops[12] = 12'h210;  // WE_W=1, A_Sel=0(KI), D_Sel=00(X), LU_Op=01(OR)
        test_ops[13] = 12'h310;  // WE_W=1, A_Sel=1(DI), D_Sel=00(X), LU_Op=01(OR)
        test_ops[14] = 12'h220;  // WE_W=1, A_Sel=0(KI), D_Sel=00(X), LU_Op=10(XOR)
        test_ops[15] = 12'h320;  // WE_W=1, A_Sel=1(DI), D_Sel=00(X), LU_Op=10(XOR)

        success = 1'b0;
        for (i = 0; i < 16; i = i + 1) begin
            // Set up inputs
            @(negedge Clk);
            CE     <= 1'b1;
            ALU_Op <= test_ops[i];
            DI     <= di_val;
            KI     <= ki_val;
            WE_PSW <= 1'b0;
            @(posedge Clk);
            #1;
            // Check if W was updated (WE_W=1 in all test_ops)
            // We consider it a success if W matches DO (meaning the write worked)
            if (W === DO) begin
                success = 1'b1;
                w_value = W;
                break;
            end
        end

        if (!success) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Cannot find a working ALU_Op encoding to write W");
        end
    endtask

    // Main test sequence
    initial begin
        reg [7:0] w_after_write;
        reg [7:0] do_captured;

        // Initialize signals
        Clk   = 1'b0;
        Rst   = 1'b0;
        CE    = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI    = 8'h00;
        KI    = 8'h00;

        // ------------------------------------------------------------
        // Scenario 1: reset_active
        // After reset, W should be cleared to 0.
        // ------------------------------------------------------------
        $display("Checking reset_active...");
        apply_reset();

        // ------------------------------------------------------------
        // Scenario 2: write_enabled
        // When CE=1 and WE_W (ALU_Op[9]) = 1, W should be updated to DO
        // on the rising edge. We verify this by performing writes and
        // checking that W equals DO after the clock edge.
        // ------------------------------------------------------------
        $display("Checking write_enabled...");

        // Write 0x55 to W using verified_write
        verified_write(12'h200, 8'h00, 8'h55, 1'b0, do_captured);
        if (W !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_enabled: W should be 0x55, Got 0x%02h", W);
        end

        // Write 0xAA to W
        verified_write(12'h200, 8'h00, 8'hAA, 1'b0, do_captured);
        if (W !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_enabled: W should be 0xAA, Got 0x%02h", W);
        end

        // Write 0xFF to W
        verified_write(12'h200, 8'h00, 8'hFF, 1'b0, do_captured);
        if (W !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_enabled: W should be 0xFF, Got 0x%02h", W);
        end

        // Write 0x00 to W
        verified_write(12'h200, 8'h00, 8'h00, 1'b0, do_captured);
        if (W !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_enabled: W should be 0x00, Got 0x%02h", W);
        end

        // ------------------------------------------------------------
        // Scenario 3: write_disabled
        // When CE=1 and WE_W (ALU_Op[9]) = 0, W should retain its value.
        // First, set W to a known value using a verified write.
        // Then, perform an operation with WE_W=0 and verify W unchanged.
        // ------------------------------------------------------------
        $display("Checking write_disabled...");

        // Set W to 0x5A using a verified write
        verified_write(12'h200, 8'h00, 8'h5A, 1'b0, do_captured);
        if (W !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Precondition failed: W should be 0x5A, Got 0x%02h", W);
        end

        // Now disable write (WE_W=0) and change inputs
        @(negedge Clk);
        CE     <= 1'b1;
        ALU_Op <= 12'h000; // WE_W=0, all other bits 0
        DI     <= 8'h3C;
        KI     <= 8'h3C;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        #1;
        if (W !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_disabled: W should retain 0x5A, Got 0x%02h", W);
        end

        // Change inputs again, still WE_W=0
        @(negedge Clk);
        DI     <= 8'h99;
        KI     <= 8'h99;
        @(posedge Clk);
        #1;
        if (W !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_disabled: W should retain 0x5A again, Got 0x%02h", W);
        end

        // ------------------------------------------------------------
        // Scenario 4: clock_disabled
        // When CE=0, W should retain its value regardless of WE_W.
        // First, set W to a known value.
        // Then, set CE=0, WE_W=1, change inputs, and verify W unchanged.
        // ------------------------------------------------------------
        $display("Checking clock_disabled...");

        // Set W to 0x3C using a verified write
        verified_write(12'h200, 8'h00, 8'h3C, 1'b0, do_captured);
        if (W !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Precondition failed: W should be 0x3C, Got 0x%02h", W);
        end

        // Now disable CE, set WE_W=1, change inputs
        @(negedge Clk);
        CE     <= 1'b0;
        ALU_Op <= 12'h200; // WE_W=1
        DI     <= 8'hFF;
        KI     <= 8'hFF;
        WE_PSW <= 1'b0;
        // Wait a few cycles to ensure no update
        wait_cycles(3);
        if (W !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] clock_disabled: W should retain 0x3C when CE=0, Got 0x%02h", W);
        end

        // Also test with WE_W=0 and CE=0
        @(negedge Clk);
        ALU_Op <= 12'h000; // WE_W=0
        DI     <= 8'h00;
        KI     <= 8'h00;
        wait_cycles(2);
        if (W !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] clock_disabled: W should retain 0x3C when CE=0 and WE_W=0, Got 0x%02h", W);
        end

        // ------------------------------------------------------------
        // Additional corner case: CE transitions from 0 to 1 with WE_W=1
        // Ensure W updates on the first enabled clock edge.
        // ------------------------------------------------------------
        $display("Checking CE transition...");

        // W is currently 0x3C. Enable CE with WE_W=1 and new value.
        verified_write(12'h200, 8'h00, 8'hA5, 1'b0, do_captured);
        if (W !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] CE transition: W should update to 0xA5, Got 0x%02h", W);
        end

        // ------------------------------------------------------------
        // Additional corner case: Reset while CE=1, WE_W=1
        // After reset, W should be 0.
        // ------------------------------------------------------------
        $display("Checking reset during operation...");

        // Set W to some value first
        verified_write(12'h200, 8'h00, 8'h77, 1'b0, do_captured);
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
