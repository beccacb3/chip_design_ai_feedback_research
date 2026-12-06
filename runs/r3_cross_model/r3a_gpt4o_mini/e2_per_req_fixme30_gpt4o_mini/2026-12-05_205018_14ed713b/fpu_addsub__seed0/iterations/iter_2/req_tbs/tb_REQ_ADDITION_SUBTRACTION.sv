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
        forever #5 clk = ~clk; // 10 time units clock period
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
        #10 test_addition_operation();
        #10 test_subtraction_operation();
        #10 test_sum_overflow();
        #10 test_no_sum_overflow();
        #10 test_diff_shift_gt_exponent();
        #10 test_diff_shift_et_55();
        #10 test_a_magnitude_ge_b();
        #10 test_b_magnitude_gt_a();
        
        $display("PASS: [REQ_ADDITION_SUBTRACTION]");
        $finish;
    end

    // Task for addition operation
    task test_addition_operation();
        enable = 1;
        fpu_op = ADD_OP;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        wait_for_ready();
        check_result(64'h4010000000000000); // Expected result: 4.0
    endtask

    // Task for subtraction operation
    task test_subtraction_operation();
        enable = 1;
        fpu_op = SUB_OP;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        wait_for_ready();
        check_result(64'h4000000000000000); // Expected result: 1.0
    endtask

    // Task for sum overflow
    task test_sum_overflow();
        enable = 1;
        fpu_op = ADD_OP;
        opa = 64'h7FF0000000000000; // Infinity
        opb = 64'h7FF0000000000000; // Infinity
        wait_for_ready();
        check_result(64'h7FF0000000000000); // Expected result: Infinity
    endtask

    // Task for no sum overflow
    task test_no_sum_overflow();
        enable = 1;
        fpu_op = ADD_OP;
        opa = 64'h7FEFFFFFFFFFFFFF; // Max finite value
        opb = 64'h0000000000000001; // Smallest positive value
        wait_for_ready();
        check_result(64'h7FEFFFFFFFFFFFFF); // Expected result: Max finite value
    endtask

    // Task for diff shift greater than exponent
    task test_diff_shift_gt_exponent();
        enable = 1;
        fpu_op = SUB_OP;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        wait_for_ready();
        check_result(64'h3FF0000000000000); // Expected result: 1.0
    endtask

    // Task for diff shift equal to 55
    task test_diff_shift_et_55();
        enable = 1;
        fpu_op = SUB_OP;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FE0000000000000; // 0.5
        wait_for_ready();
        check_result(64'h3FE0000000000000); // Expected result: 1.5
    endtask

    // Task for a magnitude greater than or equal to b
    task test_a_magnitude_ge_b();
        enable = 1;
        fpu_op = ADD_OP;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        wait_for_ready();
        check_result(64'h4000000000000000); // Expected result: 3.0
    endtask

    // Task for b magnitude greater than a
    task test_b_magnitude_gt_a();
        enable = 1;
        fpu_op = SUB_OP;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        wait_for_ready();
        check_result(64'hBFF0000000000000); // Expected result: -1.0
    endtask

    // Function to wait for the result to be ready
    task wait_for_ready();
        // Wait until ready is asserted
        wait (ready == 1);
        #10; // Additional delay to ensure output is stable
    endtask

    // Function to check results
    function void check_result(input [63:0] expected);
        if (ready !== 1) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Result not ready");
        end
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Expected %h, got %h", expected, out);
        end
    endfunction

endmodule
