module tb_REQ_OPERAND_ALIGNMENT;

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
        #10 test_operand_alignment();
        #10 $display("PASS: [REQ_OPERAND_ALIGNMENT]"); $finish;
    end

    // Test task for operand alignment
    task test_operand_alignment();
        // Case 1: Alignment shift
        enable = 1;
        fpu_op = ADD_OP;
        rmode = ROUND_NEAREST;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10; // Wait for processing
        wait(ready);
        check_alignment(1); // Expect alignment shift

        // Case 2: No alignment shift
        enable = 1;
        fpu_op = ADD_OP;
        rmode = ROUND_NEAREST;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        #10; // Wait for processing
        wait(ready);
        check_alignment(0); // Expect no alignment shift

        // Case 3: Bits shifted out
        enable = 1;
        fpu_op = ADD_OP;
        rmode = ROUND_NEAREST;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000001; // 1.0000000000000002
        #10; // Wait for processing
        wait(ready);
        check_bits_shifted_out(1); // Expect bits shifted out

        // Case 4: No bits shifted out
        enable = 1;
        fpu_op = ADD_OP;
        rmode = ROUND_NEAREST;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10; // Wait for processing
        wait(ready);
        check_bits_shifted_out(0); // Expect no bits shifted out

        // Case 5: Small operand zero exponent
        enable = 1;
        fpu_op = ADD_OP;
        rmode = ROUND_NEAREST;
        opa = 64'h0000000000000000; // 0.0
        opb = 64'h3FF0000000000000; // 1.0
        #10; // Wait for processing
        wait(ready);
        check_small_operand_exponent(0); // Expect zero exponent

        // Case 6: Small operand non-zero exponent
        enable = 1;
        fpu_op = ADD_OP;
        rmode = ROUND_NEAREST;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FE0000000000000; // 0.5
        #10; // Wait for processing
        wait(ready);
        check_small_operand_exponent(1); // Expect non-zero exponent
    endtask

    // Check alignment
    task check_alignment(input bit expected_shift);
        if (expected_shift && (out[62:52] == 11'b00000000000)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Alignment shift failed.");
        end
        if (!expected_shift && (out[62:52] != 11'b00000000000)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] No alignment shift failed.");
        end
    endtask

    // Check bits shifted out
    task check_bits_shifted_out(input bit expected_shifted_out);
        // Assuming we have a way to check bits shifted out
        // This is a placeholder for actual checking logic
        // Here we assume that the DUT has a way to indicate bits shifted out
        // For example, we could check a specific output or internal state
        // This is a simplified assumption for demonstration purposes
        if (expected_shifted_out && (/* condition for bits shifted out */)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Expected bits shifted out.");
        end
        if (!expected_shifted_out && (/* condition for no bits shifted out */)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Expected no bits shifted out.");
        end
    endtask

    // Check small operand exponent
    task check_small_operand_exponent(input bit expected_zero);
        // Assuming we have a way to check the exponent of the smaller operand
        // This is a placeholder for actual checking logic
        // Here we assume that the exponent can be derived from the output
        // This is a simplified assumption for demonstration purposes
        if (expected_zero && (/* condition for zero exponent */)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Expected small operand to have zero exponent.");
        end
        if (!expected_zero && (/* condition for non-zero exponent */)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Expected small operand to have non-zero exponent.");
        end
    endtask

endmodule
