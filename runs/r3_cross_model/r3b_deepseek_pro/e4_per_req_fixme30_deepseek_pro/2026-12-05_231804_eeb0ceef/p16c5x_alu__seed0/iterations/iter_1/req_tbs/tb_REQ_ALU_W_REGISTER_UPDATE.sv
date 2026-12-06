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

    // Task: apply a clock cycle with CE high and WE_W=1, capture DO into expected_W
    // We do not assume what DO will be; we read DO after the edge and use it as expected_W.
    // This tests that W gets updated to whatever DO is when CE=1 and WE_W=1.
    task automatic do_write_cycle();
        reg [7:0] captured_DO;
        CE = 1'b1;
        // WE_W is ALU_Op[9]; set it to 1
        ALU_Op[9] = 1'b1;
        @(posedge Clk);
        @(negedge Clk); // sample after update
        captured_DO = DO;
        expected_W = captured_DO;
        if (W !== expected_W) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Write cycle: W is %h, expected %h (DO)", W, expected_W);
        end
    endtask

    // Task: apply a clock cycle with CE low and WE_W=1, check W retains value
    task automatic do_retain_cycle_ce_low(reg [7:0] current_expected);
        // Change inputs to something else, but CE low, so W should not change
        KI = 8'hFF;
        DI = 8'hFF;
        ALU_Op = 12'h200; // WE_W=1, but CE=0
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
        // Write several times with different input values to exercise W update
        // Test 1: Write with KI=8'h55, DI=8'h00
        KI = 8'h55;
        DI = 8'h00;
        do_write_cycle();

        // Test 2: Write with KI=8'hAA, DI=8'hFF
        KI = 8'hAA;
        DI = 8'hFF;
        do_write_cycle();

        // Test 3: Write with KI=8'hFF, DI=8'h00
        KI = 8'hFF;
        DI = 8'h00;
        do_write_cycle();

        // Test 4: Write with KI=8'h00, DI=8'h00
        KI = 8'h00;
        DI = 8'h00;
        do_write_cycle();

        // Scenario: write_disabled (WE_W=0)
        // W should retain last written value
        do_write_disabled_cycle(expected_W);

        // Write a new value and then disable write again
        KI = 8'h3C;
        DI = 8'h00;
        do_write_cycle();
        do_write_disabled_cycle(expected_W);

        // Scenario: clock_disabled (CE=0)
        // W should retain value
        do_retain_cycle_ce_low(expected_W);

        // Write another value and test CE low again
        KI = 8'hC3;
        DI = 8'h00;
        do_write_cycle();
        do_retain_cycle_ce_low(expected_W);

        // Test reset again after some operations
        apply_reset();
        // After reset, expected_W is 00
        // Verify that subsequent write works
        KI = 8'h7E;
        DI = 8'h00;
        do_write_cycle();

        // Test that WE_W=0 with CE=1 does not change W even if inputs change
        do_write_disabled_cycle(expected_W);

        // Test that CE=0 with WE_W=1 does not change W
        do_retain_cycle_ce_low(expected_W);

        // Additional corner: write with value 0, then check
        KI = 8'h00;
        DI = 8'h00;
        do_write_cycle();
        do_retain_cycle_ce_low(expected_W);

        // Test: CE=0 and WE_W=0, W should retain
        KI = 8'hFF;
        DI = 8'hFF;
        ALU_Op = 12'h000; // WE_W=0
        CE = 1'b0;
        @(posedge Clk);
        @(negedge Clk);
        if (W !== expected_W) begin
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] CE=0 WE_W=0: W changed to %h, expected %h", W, expected_W);
        end

        $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
        $finish;
    end

endmodule
