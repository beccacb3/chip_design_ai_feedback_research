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
        #10;
        rst = 0;
        #10;

        // Test cases
        test_addition_operation();
        test_subtraction_operation();
        test_sum_overflow();
        test_no_sum_overflow();
        test_diff_shift_gt_exponent();
        test_diff_shift_et_55();
        test_a_magnitude_ge_b();
        test_b_magnitude_gt_a();

        $display("PASS: [REQ_ADDITION_SUBTRACTION]");
        $finish;
    end

    // Task for addition operation
    task test_addition_operation();
        enable = 1;
        fpu_op = ADD_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        #10; // Wait for operation to complete
        if (ready !== 1) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Addition not ready");
        if (out !== 64'h4000000000000000) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Addition result incorrect");
        enable = 0;
    endtask

    // Task for subtraction operation
    task test_subtraction_operation();
        enable = 1;
        fpu_op = SUB_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10; // Wait for operation to complete
        if (ready !== 1) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Subtraction not ready");
        if (out !== 64'h3FF0000000000000) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Subtraction result incorrect");
        enable = 0;
    endtask

    // Task for sum overflow
    task test_sum_overflow();
        enable = 1;
        fpu_op = ADD_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h7FF0000000000000; // Infinity
        opb = 64'h4000000000000000; // 2.0
        #10; // Wait for operation to complete
        if (ready !== 1) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Overflow not ready");
        if (out !== 64'h7FF0000000000000) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Overflow result incorrect");
        enable = 0;
    endtask

    // Task for no sum overflow
    task test_no_sum_overflow();
        enable = 1;
        fpu_op = ADD_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10; // Wait for operation to complete
        if (ready !== 1) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] No overflow not ready");
        if (out !== 64'h4000000000000000) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] No overflow result incorrect");
        enable = 0;
    endtask

    // Task for diff shift greater than exponent
    task test_diff_shift_gt_exponent();
        enable = 1;
        fpu_op = SUB_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10; // Wait for operation to complete
        if (ready !== 1) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Diff shift greater than exponent not ready");
        if (out !== 64'h3F80000000000000) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Diff shift greater than exponent result incorrect");
        enable = 0;
    endtask

    // Task for diff shift equal to 55
    task test_diff_shift_et_55();
        enable = 1;
        fpu_op = SUB_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10; // Wait for operation to complete
        if (ready !== 1) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Diff shift equal to 55 not ready");
        if (out !== 64'h3F80000000000000) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Diff shift equal to 55 result incorrect");
        enable = 0;
    endtask

    // Task for a magnitude greater than or equal to b
    task test_a_magnitude_ge_b();
        enable = 1;
        fpu_op = SUB_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10; // Wait for operation to complete
        if (ready !== 1) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] A magnitude greater than or equal to B not ready");
        if (out !== 64'h3F8000000000000000) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] A magnitude greater than or equal to B result incorrect");
        enable = 0;
    endtask

    // Task for b magnitude greater than a
    task test_b_magnitude_gt_a();
        enable = 1;
        fpu_op = SUB_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        #10; // Wait for operation to complete
        if (ready !== 1) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] B magnitude greater than A not ready");
        if (out !== 64'hBF80000000000000) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] B magnitude greater than A result incorrect");
        enable = 0;
    endtask

endmodule
