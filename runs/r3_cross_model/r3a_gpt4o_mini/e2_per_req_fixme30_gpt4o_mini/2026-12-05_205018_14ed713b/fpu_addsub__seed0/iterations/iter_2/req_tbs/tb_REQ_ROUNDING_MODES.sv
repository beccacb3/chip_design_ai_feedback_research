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
        #(CLK_PERIOD);
        rst = 0;

        // Test cases for rounding modes
        test_rounding_modes();
        
        // End simulation
        $display("PASS: [REQ_ROUNDING_MODES]");
        $finish;
    end

    // Task to test rounding modes
    task test_rounding_modes();
        // Test round-to-nearest-even
        perform_operation(64'h4000000000000000, 64'h4000000000000000, 0, 2'b00, 64'h4000000000000000); // 2.0 + 2.0 = 4.0
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 1, 2'b00, 64'h3FFFFFFFFFFFFFFF); // 2.0 - 2.0 = 0.0

        // Test round-toward-zero
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 0, 2'b01, 64'h4000000000000000); // 2.0 + 2.0 = 4.0
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 1, 2'b01, 64'h3FFFFFFFFFFFFFFF); // 2.0 - 2.0 = 0.0

        // Test round-toward-positive-infinity
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 0, 2'b10, 64'h4000000000000000); // 2.0 + 2.0 = 4.0
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 1, 2'b10, 64'h4000000000000000); // 2.0 - 2.0 = 0.0

        // Test round-toward-negative-infinity
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 0, 2'b11, 64'h4000000000000000); // 2.0 + 2.0 = 4.0
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 1, 2'b11, 64'h3FFFFFFFFFFFFFFF); // 2.0 - 2.0 = 0.0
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

            // Wait for one clock cycle to allow the DUT to process the enable signal
            @(posedge clk);
            // Wait for another clock cycle to ensure the operation starts
            @(posedge clk);

            // Wait for the operation to complete
            @(posedge clk);
            // Wait for the ready signal to be asserted
            wait(ready);

            // Check the output
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Expected %h, got %h for opa=%h, opb=%h, op=%b, rmode=%b", expected, out, opa, opb, fpu_op, rmode);
            end

            // Disable the module for the next operation
            enable = 0;
        end
    endtask

endmodule
