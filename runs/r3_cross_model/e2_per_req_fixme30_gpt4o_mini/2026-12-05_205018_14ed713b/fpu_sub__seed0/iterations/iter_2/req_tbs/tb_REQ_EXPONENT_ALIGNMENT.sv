module tb_REQ_EXPONENT_ALIGNMENT;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg [63:0] opa;
    reg [63:0] opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;

    // Instantiate the DUT
    fpu_sub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .opa(opa),
        .opb(opb),
        .fpu_op(fpu_op),
        .sign(sign),
        .diff_2(diff_2),
        .exponent_2(exponent_2)
    );

    // Clock Generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test Procedure
    initial begin
        // Reset DUT
        rst = 1;
        enable = 0;
        opa = 64'b0;
        opb = 64'b0;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        
        rst = 0;
        #(CLK_PERIOD);

        // Test Cases
        test_normal_exponent_difference();
        test_large_norm_small_denorm_difference();
        test_equal_exponents();

        $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
        $finish;
    end

    // Task for normal exponent difference
    task test_normal_exponent_difference();
        // Example: opa = 1.5 (0x3FF8000000000000), opb = 0.5 (0x3FE0000000000000)
        opa = 64'h3FF8000000000000; // 1.5
        opb = 64'h3FE0000000000000; // 0.5
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD); // Allow time for DUT to process
        enable = 0;
        #(CLK_PERIOD); // Wait for output to settle

        // Check expected results
        if (sign !== 0) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected sign 0 for 1.5 - 0.5");
        if (diff_2 !== 56'h00000000000000) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected diff_2 0x00000000000000 for 1.5 - 0.5");
        if (exponent_2 !== 11'b01111111111) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected exponent_2 0x3FF for 1.5 - 0.5");
    endtask

    // Task for large normalized and small denormalized difference
    task test_large_norm_small_denorm_difference();
        // Example: opa = 1.0 (0x3FF0000000000000), opb = 0.1 (denormalized)
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h0000000000000001; // Denormalized small value
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD); // Allow time for DUT to process
        enable = 0;
        #(CLK_PERIOD); // Wait for output to settle

        // Check expected results
        if (sign !== 0) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected sign 0 for 1.0 - denorm");
        if (diff_2 !== 56'h00000000000000) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected diff_2 0x00000000000000 for 1.0 - denorm");
        if (exponent_2 !== 11'b01111111111) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected exponent_2 0x3FF for 1.0 - denorm");
    endtask

    // Task for equal exponents
    task test_equal_exponents();
        // Example: opa = 2.0 (0x4000000000000000), opb = 1.0 (0x3FF0000000000000)
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD); // Allow time for DUT to process
        enable = 0;
        #(CLK_PERIOD); // Wait for output to settle

        // Check expected results
        if (sign !== 0) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected sign 0 for 2.0 - 1.0");
        if (diff_2 !== 56'h00000000000000) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected diff_2 0x00000000000000 for 2.0 - 1.0");
        if (exponent_2 !== 11'b01111111111) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected exponent_2 0x3FF for 2.0 - 1.0");
    endtask

endmodule
