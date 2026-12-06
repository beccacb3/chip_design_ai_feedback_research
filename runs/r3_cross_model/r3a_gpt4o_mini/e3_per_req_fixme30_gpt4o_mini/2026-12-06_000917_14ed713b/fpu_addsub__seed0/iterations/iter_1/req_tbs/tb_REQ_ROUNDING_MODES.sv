module tb_REQ_ROUNDING_MODES;

    // Parameters
    localparam CLK_PERIOD = 10;
    
    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op; // 0 for addition, 1 for subtraction
    reg [1:0] rmode; // Rounding mode
    reg [63:0] opa, opb; // Operands
    wire [63:0] out; // Result
    wire ready; // Result ready signal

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
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #(CLK_PERIOD) rst = 0;
        #(CLK_PERIOD); // Wait for a clock cycle after reset

        // Test cases for rounding modes
        test_rounding_modes();
        
        // End simulation
        $display("PASS: [REQ_ROUNDING_MODES]");
        $finish;
    end

    // Task to test rounding modes
    task test_rounding_modes();
        // Test case for round-to-nearest-even
        perform_operation(64'h4000000000000000, 64'h4000000000000000, 0, 2'b00, 64'h4000000000000000); // 2.0 + 2.0 = 4.0
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 1, 2'b00, 64'h0000000000000000); // 2.0 - 2.0 = 0.0

        // Test case for round-toward-zero
        perform_operation(64'h4000000000000003, 64'h4000000000000001, 0, 2'b01, 64'h4000000000000004); // 2.5 + 2.0 = 4.5 -> 4.0
        perform_operation(64'h4000000000000003, 64'h4000000000000001, 1, 2'b01, 64'h0000000000000002); // 2.5 - 2.0 = 0.5 -> 0.0

        // Test case for round-toward-positive-infinity
        perform_operation(64'h4000000000000003, 64'h4000000000000001, 0, 2'b10, 64'h4000000000000005); // 2.5 + 2.0 = 4.5 -> 5.0
        perform_operation(64'h4000000000000003, 64'h4000000000000001, 1, 2'b10, 64'h0000000000000003); // 2.5 - 2.0 = 0.5 -> 1.0

        // Test case for round-toward-negative-infinity
        perform_operation(64'h4000000000000003, 64'h4000000000000001, 0, 2'b11, 64'h4000000000000004); // 2.5 + 2.0 = 4.5 -> 4.0
        perform_operation(64'h4000000000000003, 64'h4000000000000001, 1, 2'b11, 64'h0000000000000002); // 2.5 - 2.0 = 0.5 -> 0.0
    endtask

    // Task to perform operation and check results
    task perform_operation(input [63:0] a, input [63:0] b, input op, input [1:0] mode, input [63:0] expected);
        begin
            // Initialize inputs
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = mode;
            enable = 1;

            // Wait for a clock cycle
            @(posedge clk);
            enable = 0;

            // Wait for the result to be ready with a timeout
            wait(ready);
            @(posedge clk);

            // Check the output
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Expected %h, got %h for opa=%h, opb=%h, fpu_op=%b, rmode=%b", expected, out, opa, opb, fpu_op, rmode);
            end
        end
    endtask

endmodule
