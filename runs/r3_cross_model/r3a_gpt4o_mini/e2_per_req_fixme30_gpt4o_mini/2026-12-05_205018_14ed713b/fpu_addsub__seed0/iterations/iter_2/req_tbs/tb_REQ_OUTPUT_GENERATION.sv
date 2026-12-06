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
        forever #5 clk = ~clk; // 10 time units period
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;

        // Test cases
        test_output_generation(64'h4000000000000000, 64'h4000000000000000, ADD_OP, ROUND_NEAREST, 64'h4000000000000000, 1); // Normal addition
        test_output_generation(64'h4000000000000000, 64'hC000000000000000, SUB_OP, ROUND_NEAREST, 64'h8000000000000000, 1); // Normal subtraction
        test_output_generation(64'h7FF0000000000000, 64'h7FF0000000000000, ADD_OP, ROUND_NEAREST, 64'h7FF0000000000000, 1); // Infinity addition
        test_output_generation(64'h7FF0000000000000, 64'h8000000000000000, ADD_OP, ROUND_NEAREST, 64'h7FF0000000000000, 1); // Infinity and -Infinity
        test_output_generation(64'h7FF8000000000000, 64'h4000000000000000, ADD_OP, ROUND_NEAREST, 64'h7FF8000000000000, 1); // NaN addition
        test_output_generation(64'h0000000000000000, 64'h0000000000000000, ADD_OP, ROUND_NEAREST, 64'h0000000000000000, 1); // Zero addition

        // Finish simulation
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end

    // Task to perform the output generation test
    task test_output_generation(
        input [63:0] a,
        input [63:0] b,
        input op,
        input [1:0] mode,
        input [63:0] expected_out,
        input expected_ready
    );
        begin
            // Initialize inputs
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = mode;
            enable = 1;

            // Wait for the output to be ready
            @(posedge clk); // Assert enable on the rising edge of clk
            // Wait until ready is asserted or timeout
            wait(ready || $time > 100000); // Timeout after a certain time

            // Check output
            if (ready !== expected_ready) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Expected ready signal %0d, got %0d", expected_ready, ready);
            end

            if (ready) begin
                if (out !== expected_out) begin
                    $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Expected output %h, got %h", expected_out, out);
                end
            end

            // Disable for next test
            enable = 0;
            @(posedge clk); // Wait for a clock cycle
        end
    endtask

endmodule
