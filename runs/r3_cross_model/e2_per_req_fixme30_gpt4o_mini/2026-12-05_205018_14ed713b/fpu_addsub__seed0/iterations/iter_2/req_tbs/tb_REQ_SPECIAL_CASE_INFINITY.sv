module tb_REQ_SPECIAL_CASE_INFINITY;

    // Parameters
    localparam INFINITY = 64'h7FF0000000000000; // Positive Infinity
    localparam NEG_INFINITY = 64'hFFF0000000000000; // Negative Infinity
    localparam NaN = 64'h7FFFFFFFFFFFFFFF; // NaN representation

    // DUT signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op; // 0 for add, 1 for sub
    reg [1:0] rmode; // Rounding mode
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
        forever #5 clk = ~clk; // 10 time units period
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;
        #10;

        // Test cases for infinity handling
        test_infinity_cases();
        
        // If all tests pass
        $display("PASS: [REQ_SPECIAL_CASE_INFINITY]");
        $finish;
    end

    // Task to test infinity cases
    task test_infinity_cases();
        // Case 1: opa is positive infinity
        opa = INFINITY; opb = 64'h0000000000000001; // Add small number
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        enable = 1;
        #10; // Wait for operation to settle
        enable = 0; // Disable after operation
        #10; // Wait for ready signal
        check_infinity_result(out, ready, 1); // Expect ready to be high

        // Case 2: opb is positive infinity
        opa = 64'h0000000000000001; opb = INFINITY; // Add small number
        fpu_op = 0; // Addition
        enable = 1;
        #10; // Wait for operation to settle
        enable = 0; // Disable after operation
        #10; // Wait for ready signal
        check_infinity_result(out, ready, 1); // Expect ready to be high

        // Case 3: both operands are positive infinity
        opa = INFINITY; opb = INFINITY; // Add infinity
        fpu_op = 0; // Addition
        enable = 1;
        #10; // Wait for operation to settle
        enable = 0; // Disable after operation
        #10; // Wait for ready signal
        check_infinity_result(out, ready, 1); // Expect ready to be high

        // Case 4: opa is negative infinity
        opa = NEG_INFINITY; opb = 64'h0000000000000001; // Add small number
        fpu_op = 0; // Addition
        enable = 1;
        #10; // Wait for operation to settle
        enable = 0; // Disable after operation
        #10; // Wait for ready signal
        check_infinity_result(out, ready, -1); // Expect ready to be high

        // Case 5: opb is negative infinity
        opa = 64'h0000000000000001; opb = NEG_INFINITY; // Add small number
        fpu_op = 0; // Addition
        enable = 1;
        #10; // Wait for operation to settle
        enable = 0; // Disable after operation
        #10; // Wait for ready signal
        check_infinity_result(out, ready, -1); // Expect ready to be high

        // Case 6: both operands are negative infinity
        opa = NEG_INFINITY; opb = NEG_INFINITY; // Add negative infinity
        fpu_op = 0; // Addition
        enable = 1;
        #10; // Wait for operation to settle
        enable = 0; // Disable after operation
        #10; // Wait for ready signal
        check_infinity_result(out, ready, -1); // Expect ready to be high

        // Case 7: opa is NaN
        opa = NaN; opb = 64'h0000000000000001; // Add small number
        fpu_op = 0; // Addition
        enable = 1;
        #10; // Wait for operation to settle
        enable = 0; // Disable after operation
        #10; // Wait for ready signal
        check_nan_result(out, ready); // Expect ready to be high

        // Case 8: opb is NaN
        opa = 64'h0000000000000001; opb = NaN; // Add small number
        fpu_op = 0; // Addition
        enable = 1;
        #10; // Wait for operation to settle
        enable = 0; // Disable after operation
        #10; // Wait for ready signal
        check_nan_result(out, ready); // Expect ready to be high
    endtask

    // Task to check infinity results
    task check_infinity_result(input [63:0] result, input wire ready_signal, input int sign);
        if (ready_signal !== 1) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Result not ready for infinity case");
        end
        if (sign == 1 && result !== INFINITY) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Expected positive infinity, got %h", result);
        end
        if (sign == -1 && result !== NEG_INFINITY) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Expected negative infinity, got %h", result);
        end
    endtask

    // Task to check NaN results
    task check_nan_result(input [63:0] result, input wire ready_signal);
        if (ready_signal !== 1) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Result not ready for NaN case");
        end
        if (result !== NaN) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Expected NaN, got %h", result);
        end
    endtask

endmodule
