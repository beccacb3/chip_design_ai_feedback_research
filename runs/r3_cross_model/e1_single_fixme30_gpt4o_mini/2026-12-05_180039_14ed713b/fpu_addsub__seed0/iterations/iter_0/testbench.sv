module tb_fpu_addsub;

    // Parameters
    localparam NUM_TESTS = 10;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa, opb;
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
        #10;

        // Run tests
        run_tests();

        // Finish simulation
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to run all tests
    task run_tests;
        integer i;
        reg [63:0] expected_out;
        reg expected_ready;

        // Test cases
        // Test 1: Simple addition
        test_case(64'h4000000000000000, 64'h4000000000000000, 0, 2'b00, 64'h4000000000000000); // 2.0 + 2.0 = 4.0

        // Test 2: Simple subtraction
        test_case(64'h4000000000000000, 64'h3FF0000000000000, 1, 2'b00, 64'h3FF0000000000000); // 2.0 - 1.0 = 1.0

        // Test 3: Addition with zero
        test_case(64'h0000000000000000, 64'h4000000000000000, 0, 2'b00, 64'h4000000000000000); // 0.0 + 2.0 = 2.0

        // Test 4: Subtraction resulting in zero
        test_case(64'h4000000000000000, 64'h4000000000000000, 1, 2'b00, 64'h0000000000000000); // 2.0 - 2.0 = 0.0

        // Test 5: Addition resulting in infinity
        test_case(64'h7FF0000000000000, 64'h0000000000000001, 0, 2'b00, 64'h7FF0000000000000); // Inf + 1 = Inf

        // Test 6: Subtraction resulting in negative infinity
        test_case(64'h0000000000000001, 64'h7FF0000000000000, 1, 2'b00, 64'hFFF0000000000000); // 1 - Inf = -Inf

        // Test 7: NaN propagation
        test_case(64'h7FF8000000000000, 64'h4000000000000000, 0, 2'b00, 64'h7FF8000000000000); // NaN + 2.0 = NaN

        // Test 8: Subtraction with NaN
        test_case(64'h4000000000000000, 64'h7FF8000000000000, 1, 2'b00, 64'h7FF8000000000000); // 2.0 - NaN = NaN

        // Test 9: Rounding mode test (round to nearest)
        test_case(64'h4000000000000001, 64'h4000000000000001, 0, 2'b00, 64'h4000000000000002); // 2.0000000000000001 + 2.0000000000000001 = 2.0 (rounds to 2.0)

        // Test 10: Rounding mode test (round towards zero)
        test_case(64'h4000000000000003, 64'h4000000000000002, 0, 2'b01, 64'h4000000000000005); // 2.0000000000000003 + 2.0000000000000002 = 4.0 (rounds to 4.0)
    endtask

    // Task to perform a single test case
    task test_case(input [63:0] a, input [63:0] b, input op, input [1:0] mode, input [63:0] expected);
        begin
            // Prepare inputs
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = mode;
            enable = 1;

            // Wait for the operation to complete
            @(posedge clk);
            @(posedge clk);
            enable = 0;

            // Wait for ready signal
            wait(ready);
            @(posedge clk);

            // Check output
            if (out !== expected) begin
                $fatal(1, "FAIL: Expected %h, got %h for opa=%h, opb=%h, fpu_op=%b, rmode=%b", expected, out, opa, opb, fpu_op, rmode);
            end
        end
    endtask

endmodule
