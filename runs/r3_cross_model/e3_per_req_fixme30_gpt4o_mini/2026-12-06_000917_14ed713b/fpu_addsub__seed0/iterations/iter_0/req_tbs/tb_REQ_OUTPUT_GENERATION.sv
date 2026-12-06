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
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Reset and stimulus generation
    initial begin
        rst = 1;
        enable = 0;
        fpu_op = ADD_OP;
        rmode = ROUND_NEAREST;
        opa = 64'h0;
        opb = 64'h0;

        #10 rst = 0; // Release reset
        #10 test_output_generation();
        #10 $display("PASS: [REQ_OUTPUT_GENERATION]"); 
        $finish;
    end

    // Test output generation
    task test_output_generation();
        // Test case 1: Normal addition
        enable = 1;
        fpu_op = ADD_OP;
        rmode = ROUND_NEAREST;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        #10 check_output(64'h4000000000000000); // Expected output: 4.0

        // Test case 2: Normal subtraction
        enable = 1;
        fpu_op = SUB_OP;
        rmode = ROUND_NEAREST;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10 check_output(64'h4000000000000000); // Expected output: 1.0

        // Test case 3: Infinity output
        enable = 1;
        fpu_op = ADD_OP;
        rmode = ROUND_NEAREST;
        opa = 64'h7FF0000000000000; // Infinity
        opb = 64'h4000000000000000; // 2.0
        #10 check_output(64'h7FF0000000000000); // Expected output: Infinity

        // Test case 4: NaN output
        enable = 1;
        fpu_op = ADD_OP;
        rmode = ROUND_NEAREST;
        opa = 64'h7FFFFFFFFFFFFFFF; // NaN
        opb = 64'h4000000000000000; // 2.0
        #10 check_output(64'h7FFFFFFFFFFFFFFF); // Expected output: NaN

        // Test case 5: Output not ready
        enable = 1;
        fpu_op = ADD_OP;
        rmode = ROUND_NEAREST;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        #5 check_ready_not_ready(); // Check if ready is not asserted yet
    endtask

    // Check output against expected value
    task check_output(input [63:0] expected);
        if (ready !== 1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output not ready when expected.");
        end
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Expected output: %h, got: %h", expected, out);
        end
    endtask

    // Check if ready signal is not asserted
    task check_ready_not_ready();
        if (ready === 1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Ready signal asserted when it should not be.");
        end
    endtask

endmodule
