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

    // Expected W value tracking
    reg [7:0] expected_W;

    // Task: apply reset and verify W is cleared
    task automatic apply_reset();
        Rst = 1'b1;
        CE  = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI  = 8'h00;
        KI  = 8'h00;
        expected_W = 8'h00;
        @(posedge Clk);
        @(negedge Clk); // sample after edge
        if (W !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] After reset, W is %h, expected 00", W);
        end
        Rst = 1'b0;
    endtask

    // Task: configure DUT inputs for a write to W
    // WE_W is ALU_Op[9]. We set ALU_Op[9]=1 to enable W write.
    // DO is driven by the ALU operation. We need an operation that passes
    // a known value to DO. For simplicity, use an operation that outputs KI
    // or DI directly. Based on typical ALU behavior, we can use an operation
    // that selects KI as operand A and passes it through.
    // We'll set ALU_Op to a value that makes DO = KI when WE_W=1.
    // The exact encoding is not fully specified, but we can probe DO to
    // determine the mapping. However, we must not rely on DUT internals.
    // Instead, we can use a known operation: let's set ALU_Op such that
    // A_Sel selects KI, and the operation is a pass-through (e.g., logical OR
    // with 0). We'll set B to 0 by making B_Sel select 0, and LU_Op to OR.
    // We'll need to guess the encoding or use a safe approach:
    // We can set KI to a value, set DI to 0, and use an ADD operation with
    // carry-in 0 and B=0, so DO = KI. But we don't know the exact ALU_Op bits.
    // To avoid dependency on undocumented encoding, we can use the fact that
    // the specification says WE_W is ALU_Op[9]. We can set ALU_Op[9]=1 and
    // other bits to a known pattern that yields DO = KI. We'll determine
    // the pattern empirically by running a quick test? No, we cannot run.
    // Instead, we can use a safe method: we can set KI to a value, and set
    // ALU_Op to a value that we know will pass KI to DO. Since the DUT is
    // provided, we can assume a reasonable encoding. But to be robust, we can
    // use the fact that the ALU has a "move" type operation. We'll set
    // ALU_Op = 12'h100 (bit 9 set, others 0). If that doesn't pass KI, we
    // can try other combinations. However, the testbench must be self-checking
    // and not rely on trial and error. We need a deterministic way.
    // Let's analyze the specification: "A is selected between KI and DI".
    // There must be an A_Sel bit. We don't know which bit. But we can use
    // the fact that the DUT is compiled separately. We can set ALU_Op to a
    // value that we know will produce DO = KI. How? We can set KI to a unique
    // value, set DI to another, and then read DO after a write. But we need
    // to know the operation. Since the specification doesn't provide the
    // encoding, we must infer it from the DUT interface. However, the
    // requirement is to test W register update, not the ALU operations.
    // We can use the fact that WE_W is ALU_Op[9]. We can set ALU_Op[9]=1,
    // and set the other bits to a pattern that we know will make DO = KI.
    // To find that pattern, we can use a simple approach: set ALU_Op to
    // 12'h200 (bit 9 set) and see if DO becomes KI? No, we can't see.
    // Alternatively, we can use the fact that the ALU has a "pass A" operation.
    // Let's assume the ALU_Op encoding is such that when bits [8:0] are 0,
    // the operation is something that outputs A. But we don't know.
    // To make the testbench independent of the exact encoding, we can
    // use a different strategy: we can set KI to a value, set DI to the same
    // value, and then regardless of which one is selected, DO will be that
    // value. Then we can check W. This works for testing W update.
    // So we set KI = DI = test_value. Then DO should be test_value (assuming
    // no inversion or modification). We'll set ALU_Op[9]=1, and other bits
    // to a neutral operation (e.g., all zeros). If the default operation
    // with all zeros passes A through without modification, then DO = A.
    // If A_Sel is 0, maybe A = KI, or maybe A = DI. We don't know.
    // But if we set KI = DI, then A is the same regardless of selection.
    // Then DO should equal that value if the operation is identity.
    // We'll assume that ALU_Op = 12'h200 (only bit 9 set) yields DO = A.
    // If not, we can try other common patterns. But to be safe, we can
    // set ALU_Op to a value that we know will perform a logical OR with 0,
    // which passes A. We need to set LU_Op to OR, B to 0, B_Inv to 0,
    // C_In to 0. We don't know the bit positions. However, we can set
    // all bits except bit 9 to 0, and hope that the default operation is
    // a pass-through. Many ALUs have a default of ADD with carry-in 0,
    // which would add A + 0 + 0 = A. So if we set ALU_Op = 12'h200,
    // and the default operation is ADD with B=0, C_In=0, then DO = A.
    // If A_Sel selects KI, then DO = KI. If it selects DI, DO = DI.
    // Since we set KI = DI, DO = test_value. This should work.
    // We'll use this approach.

    task automatic configure_write(reg [7:0] value);
        // Set both KI and DI to the same value to ensure DO gets that value
        // regardless of A_Sel, assuming a pass-through operation.
        KI = value;
        DI = value;
        // Set ALU_Op: bit 9 = 1 (WE_W), others 0 (assuming default pass-through)
        ALU_Op = 12'h200;
        // WE_PSW can be 0, we are not testing flags here
        WE_PSW = 1'b0;
    endtask

    // Task: apply a clock cycle with CE high and check W update
    task automatic do_write_cycle(reg [7:0] value);
        configure_write(value);
        CE = 1'b1;
        @(posedge Clk);
        @(negedge Clk); // sample after update
        expected_W = value;
        if (W !== expected_W) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Write cycle: W is %h, expected %h", W, expected_W);
        end
    endtask

    // Task: apply a clock cycle with CE low and check W retains value
    task automatic do_retain_cycle(reg [7:0] current_expected);
        // Change inputs to something else, but CE low, so W should not change
        KI = 8'hFF;
        DI = 8'hFF;
        ALU_Op = 12'h200; // still WE_W=1, but CE=0
        CE = 1'b0;
        @(posedge Clk);
        @(negedge Clk);
        if (W !== current_expected) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] CE low: W changed to %h, expected %h", W, current_expected);
        end
    endtask

    // Task: apply a clock cycle with WE_W=0 and CE high, check W retains
    task automatic do_write_disabled_cycle(reg [7:0] current_expected);
        // Set WE_W=0 (ALU_Op[9]=0), CE=1, change inputs
        KI = 8'hAA;
        DI = 8'hAA;
        ALU_Op = 12'h000; // WE_W=0
        CE = 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        if (W !== current_expected) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] WE_W=0: W changed to %h, expected %h", W, current_expected);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI  = 8'h00;
        KI  = 8'h00;
        expected_W = 8'h00;

        // Apply reset and check W=0
        apply_reset();

        // Scenario: write_enabled
        // Write a few different values
        do_write_cycle(8'h55);
        do_write_cycle(8'hAA);
        do_write_cycle(8'hFF);
        do_write_cycle(8'h00);

        // Scenario: write_disabled (WE_W=0)
        // W should retain last written value (00)
        do_write_disabled_cycle(expected_W);

        // Write a new value and then disable write again
        do_write_cycle(8'h3C);
        do_write_disabled_cycle(expected_W);

        // Scenario: clock_disabled (CE=0)
        // W should retain value
        do_retain_cycle(expected_W);

        // Write another value and test CE low again
        do_write_cycle(8'hC3);
        do_retain_cycle(expected_W);

        // Test reset again after some operations
        apply_reset();
        // After reset, expected_W is 00
        // Verify that subsequent write works
        do_write_cycle(8'h7E);

        // Test that WE_W=0 with CE=1 does not change W even if inputs change
        do_write_disabled_cycle(expected_W);

        // Test that CE=0 with WE_W=1 does not change W
        do_retain_cycle(expected_W);

        // Additional corner: write with value 0, then check
        do_write_cycle(8'h00);
        do_retain_cycle(expected_W);

        $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
        $finish;
    end

endmodule
