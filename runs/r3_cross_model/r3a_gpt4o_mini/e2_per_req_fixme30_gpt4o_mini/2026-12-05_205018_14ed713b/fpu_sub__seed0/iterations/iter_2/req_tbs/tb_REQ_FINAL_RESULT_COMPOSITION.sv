module tb_REQ_FINAL_RESULT_COMPOSITION;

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

    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        
        rst = 0;
        #(CLK_PERIOD);

        // Test cases
        normal_output();
        normalized_input_denormal_output();
        shift_equals_55_output();
        shift_not_55_output();

        $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
        $finish;
    end

    // Task for normal output
    task normal_output();
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction operation
        #(CLK_PERIOD);

        // Check expected output
        if (sign !== 0) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Expected sign 0 for 2.0 - 1.0");
        if (diff_2 !== 56'h00000000000001) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Expected diff_2 1 for 2.0 - 1.0");
        if (exponent_2 !== 11'b01111111111) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Expected exponent_2 1023 for 2.0 - 1.0");
    endtask

    // Task for normalized input resulting in denormal output
    task normalized_input_denormal_output();
        enable = 1;
        opa = 64'h0000000000000001; // Smallest normalized number
        opb = 64'h0000000000000002; // Next smallest normalized number
        fpu_op = 3'b000; // Subtraction operation
        #(CLK_PERIOD);

        // Check expected output
        if (sign !== 1) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Expected sign 1 for 1.0 - 2.0");
        if (diff_2 !== 56'h00000000000000) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Expected diff_2 0 for 1.0 - 2.0");
        if (exponent_2 !== 11'b00000000000) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Expected exponent_2 0 for denormal output");
    endtask

    // Task for shift equals 55 output
    task shift_equals_55_output();
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h0000000000000001; // Smallest normalized number
        fpu_op = 3'b000; // Subtraction operation
        #(CLK_PERIOD);

        // Check expected output
        if (exponent_2 !== 11'b00000000000) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Expected exponent_2 0 for shift equals 55");
        if (diff_2 !== 56'h00000000000001) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Expected diff_2 1 for shift equals 55");
    endtask

    // Task for shift not equals 55 output
    task shift_not_55_output();
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction operation
        #(CLK_PERIOD);

        // Check expected output
        if (exponent_2 !== 11'b01111111111) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Expected exponent_2 1023 for shift not equals 55");
        if (diff_2 !== 56'h00000000000001) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Expected diff_2 1 for shift not equals 55");
    endtask

endmodule
