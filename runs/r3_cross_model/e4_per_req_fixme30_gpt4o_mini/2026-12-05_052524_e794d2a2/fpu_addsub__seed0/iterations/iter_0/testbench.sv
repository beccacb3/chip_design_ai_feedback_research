`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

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

    // Test procedure
    initial begin
        // Test reset behavior
        reset_asserted();
        reset_with_enable();
        reset_without_enable();
        
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check reset asserted
    task reset_asserted();
        // Assert reset
        rst = 1;
        enable = 0;
        #CLK_PERIOD; // Wait for one clock cycle

        // Check outputs
        if (out !== 64'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Output not zero after reset asserted"); end
        if (ready !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Ready signal not low after reset asserted"); end

        // Deassert reset
        rst = 0;
        #CLK_PERIOD; // Wait for one clock cycle
    endtask

    // Task to check reset with enable
    task reset_with_enable();
        // Assert reset
        rst = 1;
        enable = 1; // Enable while reset is asserted
        #CLK_PERIOD; // Wait for one clock cycle

        // Check outputs
        if (out !== 64'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Output not zero after reset with enable asserted"); end
        if (ready !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Ready signal not low after reset with enable asserted"); end

        // Deassert reset
        rst = 0;
        #CLK_PERIOD; // Wait for one clock cycle
    endtask

    // Task to check reset without enable
    task reset_without_enable();
        // Assert reset
        rst = 1;
        enable = 0; // Disable while reset is asserted
        #CLK_PERIOD; // Wait for one clock cycle

        // Check outputs
        if (out !== 64'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Output not zero after reset without enable asserted"); end
        if (ready !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Ready signal not low after reset without enable asserted"); end

        // Deassert reset
        rst = 0;
        #CLK_PERIOD; // Wait for one clock cycle
    endtask

endmodule

// ===== Requirement Group: REQ_ADDITION_SUBTRACTION =====
module tb_REQ_ADDITION_SUBTRACTION;
    reg __req_done = 1'b0;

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
        forever #5 clk = ~clk; // 10 time units period
    end

    // Reset task
    task reset_dut;
        begin
            rst = 1;
            #10;
            rst = 0;
            #10;
        end
    endtask

    // Test addition operation
    task test_addition(input [63:0] a, input [63:0] b, input [1:0] mode);
        begin
            enable = 1;
            fpu_op = ADD_OP;
            rmode = mode;
            opa = a;
            opb = b;
            #10; // Wait for operation to settle
            if (ready) begin
                // Check expected result
                if (out !== a + b) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Addition result mismatch"); end
                end
            end
            enable = 0;
            #10; // Wait for next operation
        end
    endtask

    // Test subtraction operation
    task test_subtraction(input [63:0] a, input [63:0] b, input [1:0] mode);
        begin
            enable = 1;
            fpu_op = SUB_OP;
            rmode = mode;
            opa = a;
            opb = b;
            #10; // Wait for operation to settle
            if (ready) begin
                // Check expected result
                if (out !== a - b) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Subtraction result mismatch"); end
                end
            end
            enable = 0;
            #10; // Wait for next operation
        end
    endtask

    // Test scenarios
    initial begin
        reset_dut;

        // Test addition
        test_addition(64'h4000000000000000, 64'h4000000000000000, 2'b00); // 2.0 + 2.0
        test_addition(64'h7FF0000000000000, 64'h0000000000000001, 2'b00); // Inf + 1.0
        test_addition(64'h0000000000000000, 64'h0000000000000000, 2'b00); // 0.0 + 0.0

        // Test subtraction
        test_subtraction(64'h4000000000000000, 64'h2000000000000000, 2'b00); // 2.0 - 1.0
        test_subtraction(64'h0000000000000000, 64'h0000000000000001, 2'b00); // 0.0 - 1.0
        test_subtraction(64'h7FF0000000000000, 64'h0000000000000001, 2'b00); // Inf - 1.0

        // Additional edge cases
        test_addition(64'h7FFFFFFFFFFFFFFF, 64'h7FFFFFFFFFFFFFFF, 2'b00); // Max + Max
        test_subtraction(64'h8000000000000000, 64'h8000000000000000, 2'b00); // -Max - -Max

        // Final check
        $display("PASS: [REQ_ADDITION_SUBTRACTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ROUNDING_MODES =====
module tb_REQ_ROUNDING_MODES;
    reg __req_done = 1'b0;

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
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Round to nearest-even failed"); end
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
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Round toward zero failed"); end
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
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Round toward positive infinity failed"); end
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
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Round toward negative infinity failed"); end
            end

            // Disable rounding
            enable = 0;
            #(CLK_PERIOD);
            if (ready) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Rounding should be disabled"); end

            // Final check
            $display("PASS: [REQ_ROUNDING_MODES]");
            begin __req_done = 1'b1; wait (!__req_done); end
        end
    endtask

    // Initial block to run the tests
    initial begin
        reset_dut();
        test_rounding_modes();
    end

endmodule

// ===== Combined Top-Level Runner =====
module fpu_addsub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_ADDITION_SUBTRACTION u_REQ_ADDITION_SUBTRACTION();
    tb_REQ_ROUNDING_MODES u_REQ_ROUNDING_MODES();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_ADDITION_SUBTRACTION.__req_done && u_REQ_ROUNDING_MODES.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
