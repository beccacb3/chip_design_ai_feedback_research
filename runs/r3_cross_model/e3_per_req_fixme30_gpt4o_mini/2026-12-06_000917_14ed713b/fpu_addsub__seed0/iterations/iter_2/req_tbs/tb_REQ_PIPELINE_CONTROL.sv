module tb_REQ_PIPELINE_CONTROL;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa;
    reg [63:0] opb;
    wire [63:0] out;
    wire ready;

    // Instantiate the DUT
    fpu_addsub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .fpu_op(fpu_op),
        .rmode(rmode),
        .opa(opa),
        .opb(opb),
        .out(out),
        .ready(ready)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Task to wait for ready signal
    task wait_for_ready;
        begin
            wait (ready);
            #(CLK_PERIOD); // Allow time for output to settle
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0

        // Release reset
        #(CLK_PERIOD) rst = 0;

        // Test pipeline advance
        enable = 1;
        #(CLK_PERIOD);
        if (ready) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should not be asserted immediately after enable.");

        // Wait for processing to complete
        wait_for_ready();

        // Check that ready is asserted after processing
        if (!ready) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should be asserted after processing.");

        // Check output validity
        if (out !== 64'h4000000000000000) // Expected output for 2.0 + 2.0
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Output mismatch after processing.");

        // Disable pipeline
        enable = 0;
        #(CLK_PERIOD);
        if (ready) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should not be asserted when enable is deasserted.");

        // Re-enable and check near completion
        enable = 1;
        #(CLK_PERIOD);
        if (ready) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should not be asserted immediately after re-enable.");

        // Wait for processing to complete again
        wait_for_ready();

        // Check that ready is asserted after processing
        if (!ready) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should be asserted after processing.");

        // Check output validity again
        if (out !== 64'h4000000000000000) // Expected output for 2.0 + 2.0
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Output mismatch after re-processing.");

        // End of tests
        $display("PASS: [REQ_PIPELINE_CONTROL]");
        $finish;
    end

endmodule
