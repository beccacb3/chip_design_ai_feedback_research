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

    // Task to apply reset and check initial state
    task automatic check_reset_state();
        // After reset, all outputs and internal state should be zero/default.
        // We can only observe out and ready directly.
        // The specification says: "When the reset signal is asserted, the module
        // must initialize all internal pipeline registers, control signals, and
        // the output to their default zero states."
        // Therefore we check out == 0 and ready == 0.
        if (out !== 64'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] After reset, out is %h, expected 0", out);
        end
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] After reset, ready is %b, expected 0", ready);
        end
    endtask

    // Task to drive a complete operation and wait for ready
    // Returns when ready is observed high, or timeout.
    task automatic run_operation(
        input logic        op,
        input logic [1:0]  rm,
        input logic [63:0] a,
        input logic [63:0] b
    );
        integer timeout;
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= op;
        rmode  <= rm;
        opa    <= a;
        opb    <= b;
        @(negedge clk);
        enable <= 1'b0;
        // Wait for ready
        timeout = 0;
        while (ready !== 1'b1 && timeout < 100) begin
            @(posedge clk);
            timeout++;
        end
        if (timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_RESET] Timeout waiting for ready after operation");
        end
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

        // Apply reset at start
        rst = 1'b1;
        repeat(5) @(posedge clk);
        // Check state while reset is asserted
        check_reset_state();

        // Release reset
        @(negedge clk);
        rst = 1'b0;

        // Wait a few cycles to ensure reset release propagates
        repeat(3) @(posedge clk);

        // Scenario: reset_asserted (already covered above)
        // Now test: reset_with_enable
        // Start an operation, then assert reset mid-operation
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0; // addition
        rmode  <= 2'b00;
        opa    <= 64'h3FF0000000000000; // 1.0
        opb    <= 64'h4000000000000000; // 2.0
        @(negedge clk);
        enable <= 1'b0;

        // Wait one cycle, then assert reset while pipeline is active
        @(posedge clk);
        rst = 1'b1;
        repeat(3) @(posedge clk);
        // Check state while reset is asserted
        check_reset_state();

        // Release reset
        @(negedge clk);
        rst = 1'b0;
        repeat(3) @(posedge clk);

        // Scenario: reset_without_enable
        // Ensure no operation is pending, then assert reset
        // (enable is already low)
        rst = 1'b1;
        repeat(3) @(posedge clk);
        check_reset_state();

        // Release reset
        @(negedge clk);
        rst = 1'b0;
        repeat(3) @(posedge clk);

        // Additional check: after reset release, module should be able to
        // perform a normal operation correctly (not required by REQ_RESET
        // but confirms clean state). We just check that ready eventually
        // goes high and out is non-X. We don't check exact result here.
        run_operation(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000);
        if (out === 64'hx || out === 64'hz) begin
            $fatal(1, "FAIL: [REQ_RESET] After reset release, out is invalid: %h", out);
        end

        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
