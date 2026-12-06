module tb_REQ_RESET;

    // DUT signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic        fpu_op;
    logic [1:0]  rmode;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [63:0] out;
    logic        ready;

    // DUT instantiation
    fpu_addsub dut (
        .clk    (clk),
        .rst    (rst),
        .enable (enable),
        .fpu_op (fpu_op),
        .rmode  (rmode),
        .opa    (opa),
        .opb    (opb),
        .out    (out),
        .ready  (ready)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Maximum cycles to wait for ready before declaring timeout
    localparam int MAX_WAIT_CYCLES = 200;

    // Task to check that outputs are zero (reset state)
    task automatic check_reset_state();
        if (out !== 64'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] out is 0x%016h, expected 0x0000000000000000", out);
        end
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] ready is %b, expected 0", ready);
        end
    endtask

    // Task to wait for ready with timeout
    task automatic wait_for_ready();
        int cycles;
        cycles = 0;
        while (ready !== 1'b1 && cycles < MAX_WAIT_CYCLES) begin
            @(negedge clk);
            cycles = cycles + 1;
        end
        if (cycles >= MAX_WAIT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_RESET] Timeout waiting for ready after %0d cycles", MAX_WAIT_CYCLES);
        end
    endtask

    // Task to run a complete operation and wait for ready
    // Keeps enable asserted until ready is observed, matching pipelined DUT behavior
    task automatic run_operation(
        input logic        op,
        input logic [1:0]  rnd,
        input logic [63:0] a,
        input logic [63:0] b
    );
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= op;
        rmode  <= rnd;
        opa    <= a;
        opb    <= b;
        // Wait for ready to be asserted while keeping inputs stable
        wait_for_ready();
        // Deassert enable after operation completes
        @(negedge clk);
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode  <= 2'b00;
        opa    <= 64'h0;
        opb    <= 64'h0;
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;

        // Wait a few cycles for initialization
        repeat(3) @(negedge clk);

        // =============================================
        // Scenario: reset_asserted
        // Assert reset and check state while asserted
        // =============================================
        @(negedge clk);
        rst <= 1'b1;
        @(negedge clk);
        @(negedge clk);
        // Check state while reset is asserted
        if (out !== 64'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_asserted: During reset, out is 0x%016h, expected 0x0000000000000000", out);
        end
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_asserted: During reset, ready is %b, expected 0", ready);
        end

        // Release reset and check state immediately after
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
        check_reset_state();

        // =============================================
        // Scenario: reset_with_enable
        // Assert reset while enable is high
        // =============================================
        // First, set up inputs with enable high
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;
        rmode  <= 2'b00;
        opa    <= 64'h3FF0000000000000; // 1.0
        opb    <= 64'h4000000000000000; // 2.0
        @(negedge clk);
        // Assert reset while enable is high
        rst <= 1'b1;
        @(negedge clk);
        @(negedge clk);
        // Check state while reset is asserted with enable high
        if (out !== 64'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_with_enable: During reset, out is 0x%016h, expected 0x0000000000000000", out);
        end
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_with_enable: During reset, ready is %b, expected 0", ready);
        end
        // Release reset
        @(negedge clk);
        rst <= 1'b0;
        enable <= 1'b0;
        @(negedge clk);
        check_reset_state();

        // =============================================
        // Scenario: reset_without_enable
        // Assert reset while enable is low
        // =============================================
        @(negedge clk);
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode  <= 2'b00;
        opa    <= 64'h0;
        opb    <= 64'h0;
        @(negedge clk);
        rst <= 1'b1;
        @(negedge clk);
        @(negedge clk);
        if (out !== 64'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_without_enable: During reset, out is 0x%016h, expected 0x0000000000000000", out);
        end
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_without_enable: During reset, ready is %b, expected 0", ready);
        end
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
        check_reset_state();

        // =============================================
        // Verify pipeline is truly cleared after reset
        // Run a simple operation and check result
        // =============================================
        run_operation(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0 = 3.0
        if (out !== 64'h4008000000000000) begin // 3.0 in IEEE 754 double
            $fatal(1, "FAIL: [REQ_RESET] After reset, 1.0 + 2.0 = 0x%016h, expected 0x4008000000000000 (3.0)", out);
        end

        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
