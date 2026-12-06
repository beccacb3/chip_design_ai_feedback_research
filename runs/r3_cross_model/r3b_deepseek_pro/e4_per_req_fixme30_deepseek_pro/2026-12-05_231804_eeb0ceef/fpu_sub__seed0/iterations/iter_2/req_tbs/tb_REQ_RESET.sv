module tb_REQ_RESET;

    // DUT interface signals
    reg         clk;
    reg         rst;
    reg         enable;
    reg  [63:0] opa;
    reg  [63:0] opb;
    reg  [2:0]  fpu_op;
    wire        sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;

    // DUT instantiation
    fpu_sub dut (
        .clk        (clk),
        .rst        (rst),
        .enable     (enable),
        .opa        (opa),
        .opb        (opb),
        .fpu_op     (fpu_op),
        .sign       (sign),
        .diff_2     (diff_2),
        .exponent_2 (exponent_2)
    );

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Task to check all outputs are zero after reset
    task automatic check_reset_outputs();
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] sign is not 0 after reset, got %b", sign);
        end
        if (diff_2 !== 56'd0) begin
            $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 after reset, got %h", diff_2);
        end
        if (exponent_2 !== 11'd0) begin
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 after reset, got %h", exponent_2);
        end
    endtask

    // Task to apply non-zero stimulus to load internal registers
    task automatic apply_stimulus();
        opa     = 64'h3FF0000000000000; // 1.0 in double precision
        opb     = 64'h4000000000000000; // 2.0 in double precision
        fpu_op  = 3'b001;
        enable  = 1'b1;
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to assert reset and verify outputs are cleared
    // Waits for reset to be synchronously sampled before checking
    task automatic assert_reset_and_check();
        // Assert reset away from clock edge to avoid races
        @(negedge clk);
        rst = 1'b1;
        // Wait for two posedge cycles: first samples reset, second propagates to outputs
        @(posedge clk);
        @(posedge clk);
        // Now check outputs after reset has taken effect
        check_reset_outputs();
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize signals
        clk     = 1'b0;
        rst     = 1'b0;
        enable  = 1'b0;
        opa     = 64'd0;
        opb     = 64'd0;
        fpu_op  = 3'd0;

        // Wait for a few clock cycles to stabilize and exit any initial unknown state
        wait_cycles(5);

        // ------------------------------------------------------------
        // Scenario 1: reset_asserted
        // Description: Assert reset and verify all outputs are cleared.
        // ------------------------------------------------------------
        $display("Running scenario: reset_asserted");

        // Apply non-zero stimulus to set internal state
        apply_stimulus();
        wait_cycles(3);

        // Assert reset and verify outputs are zero
        assert_reset_and_check();

        // De-assert reset away from clock edge
        @(negedge clk);
        rst = 1'b0;
        wait_cycles(2);

        // ------------------------------------------------------------
        // Scenario 2: reset_asserted_with_enable
        // Description: Assert reset while enable is high and verify
        //              all outputs are cleared.
        // ------------------------------------------------------------
        $display("Running scenario: reset_asserted_with_enable");

        // Apply non-zero stimulus with enable high
        apply_stimulus();
        wait_cycles(3);

        // Assert reset while enable is still high
        assert_reset_and_check();

        // De-assert reset away from clock edge
        @(negedge clk);
        rst = 1'b0;
        wait_cycles(2);

        // ------------------------------------------------------------
        // Additional check: Verify that after reset de-assertion,
        // the module can accept new inputs (not stuck in reset).
        // ------------------------------------------------------------
        $display("Running additional check: post-reset operation");

        // Apply stimulus after reset
        apply_stimulus();
        wait_cycles(3);

        // Verify outputs are not all zero (module is operational)
        // This is a sanity check that the module is not permanently stuck
        if (sign === 1'b0 && diff_2 === 56'd0 && exponent_2 === 11'd0) begin
            $fatal(1, "FAIL: [REQ_RESET] Module appears stuck after reset de-assertion");
        end

        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
