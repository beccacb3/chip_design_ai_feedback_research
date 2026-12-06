module tb_REQ_SPECIAL_CASE_INFINITY;

    // Parameters
    localparam CLK_PERIOD = 10;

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
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Reset task
    task reset_dut;
        begin
            rst = 1;
            #(CLK_PERIOD) rst = 0;
        end
    endtask

    // Test task for infinity cases
    task test_infinity_cases;
        input [63:0] a;
        input [63:0] b;
        input [63:0] expected_out;
        input expected_ready;
        begin
            // Apply inputs
            opa = a;
            opb = b;
            enable = 1;
            #(CLK_PERIOD); // Allow time for DUT to process inputs

            // Wait for ready signal
            wait(ready);
            #(CLK_PERIOD); // Wait for output to settle

            // Check output
            if (out !== expected_out) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Output mismatch: expected %h, got %h", expected_out, out);
            end

            // Check ready signal
            if (ready !== expected_ready) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Ready signal mismatch: expected %b, got %b", expected_ready, ready);
            end
        end
    endtask

    // Testbench main
    initial begin
        // Initialize signals
        rst = 0;
        enable = 0;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest

        // Reset DUT
        reset_dut;

        // Test cases for infinity
        // Case 1: opa is infinity
        test_infinity_cases(64'h7FF0000000000000, 64'h4000000000000000, 64'h7FF0000000000000, 1); // Infinity + finite
        // Case 2: opb is infinity
        test_infinity_cases(64'h4000000000000000, 64'h7FF0000000000000, 64'h7FF0000000000000, 1); // Finite + Infinity
        // Case 3: both are infinity
        test_infinity_cases(64'h7FF0000000000000, 64'h7FF0000000000000, 64'h7FF0000000000000, 1); // Infinity + Infinity
        // Case 4: opa is NaN
        test_infinity_cases(64'h7FF8000000000000, 64'h4000000000000000, 64'h7FF8000000000000, 1); // NaN + finite
        // Case 5: opb is NaN
        test_infinity_cases(64'h4000000000000000, 64'h7FF8000000000000, 64'h7FF8000000000000, 1); // Finite + NaN

        // If all tests pass
        $display("PASS: [REQ_SPECIAL_CASE_INFINITY]");
        $finish;
    end

endmodule
