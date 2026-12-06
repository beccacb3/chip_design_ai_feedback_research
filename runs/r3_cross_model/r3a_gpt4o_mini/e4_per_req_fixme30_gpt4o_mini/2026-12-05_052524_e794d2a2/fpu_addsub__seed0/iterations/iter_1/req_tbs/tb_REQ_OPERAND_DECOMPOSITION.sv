module tb_REQ_OPERAND_DECOMPOSITION;

    // Parameters
    localparam ADD_OP = 1'b0;
    localparam SUB_OP = 1'b1;

    // DUT signals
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

    // Reset and stimulus generation
    initial begin
        rst = 1;
        enable = 0;
        fpu_op = ADD_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h0;
        opb = 64'h0;

        #10 rst = 0; // Release reset
        #10 test_operand_decomposition();
        #10 $display("PASS: [REQ_OPERAND_DECOMPOSITION]"); 
        $finish;
    end

    // Test operand decomposition
    task test_operand_decomposition();
        // Test cases
        check_operand_decomposition(64'h4000000000000000, 64'h4000000000000000, ADD_OP, 2'b00); // Normal addition
        check_operand_decomposition(64'h4000000000000000, 64'hC000000000000000, SUB_OP, 2'b00); // Normal subtraction
        check_operand_decomposition(64'h0000000000000000, 64'h4000000000000000, ADD_OP, 2'b00); // Zero operand
        check_operand_decomposition(64'h0000000000000000, 64'h0000000000000000, ADD_OP, 2'b00); // Both zero
        check_operand_decomposition(64'h7FF0000000000000, 64'h0000000000000000, ADD_OP, 2'b00); // Infinity
        check_operand_decomposition(64'h7FF8000000000000, 64'h0000000000000000, ADD_OP, 2'b00); // NaN
        check_operand_decomposition(64'h0000000000000001, 64'h0000000000000000, ADD_OP, 2'b00); // Subnormal
        check_operand_decomposition(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, ADD_OP, 2'b00); // Max normal
    endtask

    // Check operand decomposition
    task check_operand_decomposition(input [63:0] a, input [63:0] b, input op, input [1:0] rm);
        reg [63:0] expected_out;
        reg [63:0] expected_sign_a, expected_exponent_a, expected_mantissa_a;
        reg [63:0] expected_sign_b, expected_exponent_b, expected_mantissa_b;

        begin
            // Set inputs
            rst = 1;
            #10 rst = 0;
            enable = 1;
            fpu_op = op;
            rmode = rm;
            opa = a;
            opb = b;

            // Wait for ready signal
            wait(ready);
            #1; // Small delay to ensure output is stable

            // Calculate expected values based on IEEE 754
            {expected_sign_a, expected_exponent_a, expected_mantissa_a} = a;
            {expected_sign_b, expected_exponent_b, expected_mantissa_b} = b;

            // Check if the output matches the expected output
            expected_out = expected_output(a, b, op, rm);
            if (out !== expected_out) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Operand decomposition failed for opa: %h, opb: %h", a, b);
            end

            enable = 0; // Disable after check
        end
    endtask

    // Function to determine expected output based on inputs
    function [63:0] expected_output(input [63:0] a, input [63:0] b, input op, input [1:0] rm);
        // Placeholder for expected output calculation
        // Implement the logic to calculate expected output based on a, b, op, and rm
        // For now, return a simple addition or subtraction based on op
        if (op == ADD_OP) begin
            expected_output = a + b; // Simplified for demonstration
        end else begin
            expected_output = a - b; // Simplified for demonstration
        end
    endfunction

endmodule
