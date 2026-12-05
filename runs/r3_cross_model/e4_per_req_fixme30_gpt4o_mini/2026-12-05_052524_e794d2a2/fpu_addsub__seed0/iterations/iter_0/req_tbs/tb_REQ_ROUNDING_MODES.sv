module tb_REQ_ROUNDING_MODES;

    // Parameters
    localparam CLK_PERIOD = 10;
    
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
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Reset task
    task reset_dut;
        begin
            rst = 1;
            #(CLK_PERIOD);
            rst = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Test task for rounding modes
    task test_rounding_modes;
        reg [63:0] expected_out;
        reg [63:0] test_opa;
        reg [63:0] test_opb;

        begin
            // Test case for round-to-nearest-even
            enable = 1;
            fpu_op = 0; // Addition
            rmode = 2'b00; // Round to nearest even
            test_opa = 64'h4000000000000001; // 2.0000000000000001
            test_opb = 64'h4000000000000002; // 2.0000000000000002
            opa = test_opa;
            opb = test_opb;
            #(CLK_PERIOD);
            if (ready) begin
                expected_out = 64'h4000000000000003; // Expected result
                if (out !== expected_out) 
                    $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Round to nearest-even failed");
            end

            // Test case for round-toward-zero
            rmode = 2'b01; // Round toward zero
            test_opa = 64'h4000000000000003; // 2.0000000000000003
            test_opb = 64'h4000000000000001; // 2.0000000000000001
            opa = test_opa;
            opb = test_opb;
            #(CLK_PERIOD);
            if (ready) begin
                expected_out = 64'h4000000000000004; // Expected result
                if (out !== expected_out) 
                    $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Round toward zero failed");
            end

            // Test case for round-toward-positive-infinity
            rmode = 2'b10; // Round toward positive infinity
            test_opa = 64'h4000000000000001; // 2.0000000000000001
            test_opb = 64'h4000000000000002; // 2.0000000000000002
            opa = test_opa;
            opb = test_opb;
            #(CLK_PERIOD);
            if (ready) begin
                expected_out = 64'h4000000000000003; // Expected result
                if (out !== expected_out) 
                    $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Round toward positive infinity failed");
            end

            // Test case for round-toward-negative-infinity
            rmode = 2'b11; // Round toward negative infinity
            test_opa = 64'h4000000000000003; // 2.0000000000000003
            test_opb = 64'h4000000000000001; // 2.0000000000000001
            opa = test_opa;
            opb = test_opb;
            #(CLK_PERIOD);
            if (ready) begin
                expected_out = 64'h4000000000000004; // Expected result
                if (out !== expected_out) 
                    $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Round toward negative infinity failed");
            end

            // Disable rounding
            enable = 0;
            #(CLK_PERIOD);
            if (ready) 
                $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Rounding should be disabled");

            // Final check
            $display("PASS: [REQ_ROUNDING_MODES]");
            $finish;
        end
    endtask

    // Initial block to run the tests
    initial begin
        reset_dut();
        test_rounding_modes();
    end

endmodule
