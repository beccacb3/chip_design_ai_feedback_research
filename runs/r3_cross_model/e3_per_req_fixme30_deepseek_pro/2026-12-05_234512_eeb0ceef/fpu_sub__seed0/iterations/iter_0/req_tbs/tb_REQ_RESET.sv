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

    // Task to apply reset and check outputs
    task automatic check_reset();
        // Apply reset
        rst = 1'b1;
        enable = 1'b0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;

        // Wait a few clock cycles with reset asserted
        repeat(3) @(posedge clk);

        // Check outputs are zero after reset
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] sign is not 0 after reset, got %b", sign);
        end
        if (diff_2 !== 56'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 after reset, got %h", diff_2);
        end
        if (exponent_2 !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 after reset, got %h", exponent_2);
        end

        // Release reset
        rst = 1'b0;
        @(posedge clk);

        // Check outputs remain zero after reset release (no enable)
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] sign is not 0 after reset release, got %b", sign);
        end
        if (diff_2 !== 56'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 after reset release, got %h", diff_2);
        end
        if (exponent_2 !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 after reset release, got %h", exponent_2);
        end
    endtask

    // Task to apply reset with enable asserted and check outputs
    task automatic check_reset_with_enable();
        // Apply reset with enable high
        rst = 1'b1;
        enable = 1'b1;
        opa = 64'h3FF0000000000000; // 1.0 in double precision
        opb = 64'h4000000000000000; // 2.0 in double precision
        fpu_op = 3'b001;

        // Wait a few clock cycles with reset and enable asserted
        repeat(3) @(posedge clk);

        // Check outputs are zero despite enable being high
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] sign is not 0 after reset with enable, got %b", sign);
        end
        if (diff_2 !== 56'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 after reset with enable, got %h", diff_2);
        end
        if (exponent_2 !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 after reset with enable, got %h", exponent_2);
        end

        // Release reset while enable remains high
        rst = 1'b0;
        @(posedge clk);

        // After reset release with enable high, outputs should still be zero
        // (they will update on next clock edge if enable is sampled)
        // We check immediately after reset release
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] sign is not 0 after reset release with enable, got %b", sign);
        end
        if (diff_2 !== 56'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 after reset release with enable, got %h", diff_2);
        end
        if (exponent_2 !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 after reset release with enable, got %h", exponent_2);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;

        // Wait for initial stabilization
        repeat(2) @(posedge clk);

        // Test 1: Reset asserted (enable low)
        $display("Running test: reset_asserted");
        check_reset();

        // Test 2: Reset asserted with enable high
        $display("Running test: reset_asserted_with_enable");
        check_reset_with_enable();

        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
