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
        #10 test_operand_decomposition();
        #10 $display("PASS: [REQ_OPERAND_DECOMPOSITION]"); 
        $finish;
    end

    // Test operand decomposition
    task test_operand_decomposition();
        // Test cases
        check_operand_decomposition(64'h4000000000000000, 64'h4000000000000000, ADD_OP); // Normal addition
        check_operand_decomposition(64'h4000000000000000, 64'hC000000000000000, SUB_OP); // Normal subtraction
        check_operand_decomposition(64'h0000000000000000, 64'h4000000000000000, ADD_OP); // Zero operand
        check_operand_decomposition(64'h0000000000000000, 64'h0000000000000000, ADD_OP); // Both zero
        check_operand_decomposition(64'h7FF0000000000000, 64'h0000000000000000, ADD_OP); // Infinity
        check_operand_decomposition(64'h7FF8000000000000, 64'h0000000000000000, ADD_OP); // NaN
        check_operand_decomposition(64'h0000000000000001, 64'h0000000000000000, ADD_OP); // Subnormal
        check_operand_decomposition(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, ADD_OP); // Max normal
        check_operand_decomposition(64'h0000000000000000, 64'h7FEFFFFFFFFFFFFF, ADD_OP); // Zero and max normal
    endtask

    // Check operand decomposition
    task check_operand_decomposition(input [63:0] a, input [63:0] b, input operation);
        begin
            // Set inputs
            opa = a;
            opb = b;
            fpu_op = operation;
            enable = 1;

            // Wait for the operation to complete
            @(posedge clk);
            @(posedge clk); // Wait for two clock cycles for processing

            // Check outputs
            if (ready) begin
                // Check sign, exponent, and mantissa decomposition
                // Extract expected values
                // Note: This is a simplified check; actual checks would require more detailed bit manipulation
                if (operation == ADD_OP) begin
                    // Expected behavior for addition
                    // Check if the output is correct (this is a placeholder for actual checks)
                    if (out !== (opa + opb)) 
                        $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Addition output mismatch for opa=%h, opb=%h", opa, opb);
                end else begin
                    // Expected behavior for subtraction
                    // Check if the output is correct (this is a placeholder for actual checks)
                    if (out !== (opa - opb)) 
                        $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Subtraction output mismatch for opa=%h, opb=%h", opa, opb);
                end
            end else begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Operation not ready after processing");
            end

            // Reset enable for next test
            enable = 0;
        end
    endtask

endmodule
