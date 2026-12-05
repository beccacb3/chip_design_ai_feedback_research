module tb_REQ_OUTPUT_GENERATION;

    // Parameters
    localparam ADD_OP = 1'b0;
    localparam SUB_OP = 1'b1;
    localparam ROUND_NEAREST = 2'b00;
    localparam ROUND_ZERO = 2'b01;
    localparam ROUND_POS_INF = 2'b10;
    localparam ROUND_NEG_INF = 2'b11;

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
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;

        // Test cases
        test_output_generation(64'h4000000000000000, 64'h4000000000000000, ADD_OP, ROUND_NEAREST, 64'h4000000000000000); // 2.0 + 2.0 = 4.0
        test_output_generation(64'h4000000000000000, 64'h4000000000000000, SUB_OP, ROUND_NEAREST, 64'h0000000000000000); // 2.0 - 2.0 = 0.0
        test_output_generation(64'h7FF0000000000000, 64'h0000000000000000, ADD_OP, ROUND_NEAREST, 64'h7FF0000000000000); // Inf + 0 = Inf
        test_output_generation(64'h0000000000000000, 64'h7FF0000000000000, ADD_OP, ROUND_NEAREST, 64'h7FF0000000000000); // 0 + Inf = Inf
        test_output_generation(64'h7FF8000000000000, 64'h0000000000000000, ADD_OP, ROUND_NEAREST, 64'h7FF8000000000000); // NaN + 0 = NaN
        test_output_generation(64'h0000000000000000, 64'h7FF8000000000000, ADD_OP, ROUND_NEAREST, 64'h7FF8000000000000); // 0 + NaN = NaN
        test_output_generation(64'h7FF0000000000000, 64'h7FF0000000000000, ADD_OP, ROUND_NEAREST, 64'h7FF0000000000000); // Inf + Inf = Inf
        test_output_generation(64'h0000000000000000, 64'h0000000000000000, ADD_OP, ROUND_NEAREST, 64'h0000000000000000); // 0 + 0 = 0
        test_output_generation(64'h4000000000000000, 64'h4000000000000001, ADD_OP, ROUND_NEAREST, 64'h4000000000000002); // 2.0 + 2.0000000000000001 = 4.0
        test_output_generation(64'h4000000000000001, 64'h4000000000000000, SUB_OP, ROUND_NEAREST, 64'h0000000000000000); // 2.0000000000000001 - 2.0 = 0.0

        // End of tests
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end

    // Task to perform the output generation tests
    task test_output_generation(input [63:0] a, input [63:0] b, input operation, input [1:0] rounding_mode, input [63:0] expected_output);
        begin
            // Initialize inputs
            opa = a;
            opb = b;
            fpu_op = operation;
            rmode = rounding_mode;
            enable = 1;

            // Wait for the operation to complete
            @(posedge clk);
            @(posedge clk); // Wait for two clock cycles to ensure processing

            // Wait until ready signal is asserted
            wait (ready);

            // Check the output
            if (out !== expected_output) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Expected output: %h, got: %h", expected_output, out);
            end

            // Disable the module for the next test
            enable = 0;
            @(posedge clk); // Wait for a clock cycle
        end
    endtask

endmodule
