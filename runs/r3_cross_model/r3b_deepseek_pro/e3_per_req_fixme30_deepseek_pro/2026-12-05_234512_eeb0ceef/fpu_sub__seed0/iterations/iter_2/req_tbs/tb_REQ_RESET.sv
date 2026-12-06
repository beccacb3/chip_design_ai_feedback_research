module tb_REQ_RESET;

    // DUT signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [2:0]  fpu_op;
    logic        sign;
    logic [55:0] diff_2;
    logic [10:0] exponent_2;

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

    // Task to check outputs are zero
    task automatic check_outputs_zero;
        input [7:0] context_id;
        begin
            if (sign !== 1'b0) begin
                if (context_id == 8'd0)
                    $fatal(1, "FAIL: [REQ_RESET] sign is not 0 while reset asserted (enable low), got %b", sign);
                else if (context_id == 8'd1)
                    $fatal(1, "FAIL: [REQ_RESET] sign is not 0 after reset release (enable low), got %b", sign);
                else if (context_id == 8'd2)
                    $fatal(1, "FAIL: [REQ_RESET] sign is not 0 while reset asserted (enable high), got %b", sign);
                else
                    $fatal(1, "FAIL: [REQ_RESET] sign is not 0, got %b", sign);
            end
            if (diff_2 !== 56'h0) begin
                if (context_id == 8'd0)
                    $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 while reset asserted (enable low), got %h", diff_2);
                else if (context_id == 8'd1)
                    $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 after reset release (enable low), got %h", diff_2);
                else if (context_id == 8'd2)
                    $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 while reset asserted (enable high), got %h", diff_2);
                else
                    $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0, got %h", diff_2);
            end
            if (exponent_2 !== 11'h0) begin
                if (context_id == 8'd0)
                    $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 while reset asserted (enable low), got %h", exponent_2);
                else if (context_id == 8'd1)
                    $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 after reset release (enable low), got %h", exponent_2);
                else if (context_id == 8'd2)
                    $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 while reset asserted (enable high), got %h", exponent_2);
                else
                    $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0, got %h", exponent_2);
            end
        end
    endtask

    // Task to apply reset and check outputs while reset is asserted
    task automatic check_reset_asserted;
        begin
            // Apply reset with enable low
            rst    = 1'b1;
            enable = 1'b0;
            opa    = 64'h0;
            opb    = 64'h0;
            fpu_op = 3'b0;

            // Wait a few clock cycles with reset asserted
            repeat(3) @(posedge clk);

            // Check outputs are zero while reset is asserted
            check_outputs_zero(8'd0);

            // Release reset
            rst = 1'b0;
            @(posedge clk);

            // After reset release with enable low, outputs should remain zero
            check_outputs_zero(8'd1);
        end
    endtask

    // Task to apply reset with enable asserted and check outputs while reset is asserted
    task automatic check_reset_asserted_with_enable;
        begin
            // Apply reset with enable high and valid operands
            rst    = 1'b1;
            enable = 1'b1;
            opa    = 64'h3FF0000000000000; // 1.0 in double precision
            opb    = 64'h4000000000000000; // 2.0 in double precision
            fpu_op = 3'b001;

            // Wait a few clock cycles with reset and enable asserted
            repeat(3) @(posedge clk);

            // Check outputs are zero while reset is asserted, despite enable being high
            check_outputs_zero(8'd2);

            // Release reset while enable remains high
            rst = 1'b0;
            @(posedge clk);

            // After reset release with enable high, the DUT is allowed to compute a result.
            // The specification only requires outputs to be zero during reset, not after.
            // We do not check outputs here because the DUT will sample enable=1 and
            // valid operands on the first clock edge after reset release, producing
            // a legitimate result (which may be non-zero).
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        opa    = 64'h0;
        opb    = 64'h0;
        fpu_op = 3'b0;

        // Wait for initial stabilization
        repeat(2) @(posedge clk);

        // Test 1: Reset asserted (enable low)
        $display("Running test: reset_asserted");
        check_reset_asserted();

        // Test 2: Reset asserted with enable high
        $display("Running test: reset_asserted_with_enable");
        check_reset_asserted_with_enable();

        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
