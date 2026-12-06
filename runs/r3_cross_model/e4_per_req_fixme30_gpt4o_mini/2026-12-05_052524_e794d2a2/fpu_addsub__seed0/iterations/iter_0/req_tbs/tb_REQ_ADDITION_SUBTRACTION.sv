module tb_REQ_ADDITION_SUBTRACTION;

    // Parameters
    localparam ADD_OP = 1'b0;
    localparam SUB_OP = 1'b1;
    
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

    // Reset task
    task reset_dut;
        begin
            rst = 1;
            #10;
            rst = 0;
            #10;
        end
    endtask

    // Test addition operation
    task test_addition(input [63:0] a, input [63:0] b, input [1:0] mode);
        begin
            enable = 1;
            fpu_op = ADD_OP;
            rmode = mode;
            opa = a;
            opb = b;
            #10; // Wait for operation to settle
            if (ready) begin
                // Check expected result
                if (out !== a + b) begin
                    $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Addition result mismatch");
                end
            end
            enable = 0;
            #10; // Wait for next operation
        end
    endtask

    // Test subtraction operation
    task test_subtraction(input [63:0] a, input [63:0] b, input [1:0] mode);
        begin
            enable = 1;
            fpu_op = SUB_OP;
            rmode = mode;
            opa = a;
            opb = b;
            #10; // Wait for operation to settle
            if (ready) begin
                // Check expected result
                if (out !== a - b) begin
                    $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Subtraction result mismatch");
                end
            end
            enable = 0;
            #10; // Wait for next operation
        end
    endtask

    // Test scenarios
    initial begin
        reset_dut;

        // Test addition
        test_addition(64'h4000000000000000, 64'h4000000000000000, 2'b00); // 2.0 + 2.0
        test_addition(64'h7FF0000000000000, 64'h0000000000000001, 2'b00); // Inf + 1.0
        test_addition(64'h0000000000000000, 64'h0000000000000000, 2'b00); // 0.0 + 0.0

        // Test subtraction
        test_subtraction(64'h4000000000000000, 64'h2000000000000000, 2'b00); // 2.0 - 1.0
        test_subtraction(64'h0000000000000000, 64'h0000000000000001, 2'b00); // 0.0 - 1.0
        test_subtraction(64'h7FF0000000000000, 64'h0000000000000001, 2'b00); // Inf - 1.0

        // Additional edge cases
        test_addition(64'h7FFFFFFFFFFFFFFF, 64'h7FFFFFFFFFFFFFFF, 2'b00); // Max + Max
        test_subtraction(64'h8000000000000000, 64'h8000000000000000, 2'b00); // -Max - -Max

        // Final check
        $display("PASS: [REQ_ADDITION_SUBTRACTION]");
        $finish;
    end

endmodule
