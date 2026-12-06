module tb_REQ_RESET;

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

    // Test procedure
    initial begin
        // Test reset asserted
        rst = 1;
        enable = 0;
        #(CLK_PERIOD);
        if (out !== 64'b0 || ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Reset not initializing outputs to zero.");
        end

        // Test reset with enable
        rst = 1;
        enable = 1;
        #(CLK_PERIOD);
        if (out !== 64'b0 || ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Reset with enable not initializing outputs to zero.");
        end

        // Test reset without enable
        rst = 1;
        enable = 0;
        #(CLK_PERIOD);
        if (out !== 64'b0 || ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Reset without enable not initializing outputs to zero.");
        end

        // Release reset
        rst = 0;
        #(CLK_PERIOD);

        // Provide valid inputs and enable the DUT
        opa = 64'h4000000000000000; // Example: 2.0 in IEEE 754
        opb = 64'h4000000000000001; // Example: 2.0000000000000002 in IEEE 754
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        enable = 1; // Enable the DUT
        #(CLK_PERIOD);

        // Wait for additional clock cycles to allow DUT to process
        #(CLK_PERIOD * 2); // Wait for 2 more clock cycles

        // Check that outputs are not zero after reset is released
        if (out === 64'b0 && ready === 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Outputs should not be zero after reset is released.");
        end

        // End of tests
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
