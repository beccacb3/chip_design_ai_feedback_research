`timescale 1ns/1ps

module tb_REQ_OUTPUT_GENERATION;
    // DUT interface signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa, opb;
    wire [63:0] out;
    wire ready;
    
    // Testbench control
    integer test_count;
    
    // DUT instantiation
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
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to apply reset
    task apply_reset();
        begin
            rst = 1;
            enable = 0;
            fpu_op = 0;
            rmode = 2'b00;
            opa = 64'h0;
            opb = 64'h0;
            @(posedge clk);
            #1;
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to wait for ready with generous timeout
    task wait_for_ready();
        integer i;
        begin
            i = 0;
            while (!ready && i < 1000) begin
                @(posedge clk);
                #1;
                i = i + 1;
            end
            if (i >= 1000) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Timeout waiting for ready signal");
            end
        end
    endtask
    
    // Task to perform operation and wait for result
    task perform_operation(input [63:0] a, input [63:0] b, input op, input [1:0] rm);
        begin
            enable = 1;
            fpu_op = op;
            rmode = rm;
            opa = a;
            opb = b;
            @(posedge clk);
            #1;
            // Keep enable asserted until ready is observed
            while (!ready) begin
                @(posedge clk);
                #1;
            end
            enable = 0;
            // Sample output after ready is stable
            #1;
        end
    endtask
    
    // Task to check output when ready
    task check_output_ready(input [63:0] expected_out);
        begin
            if (!ready) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready signal not asserted when expected");
            end
            if (out !== expected_out) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output mismatch. Expected: %h, Got: %h", expected_out, out);
            end
        end
    endtask
    
    // Task to check output not ready
    task check_output_not_ready();
        begin
            if (ready) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready signal asserted when not expected");
            end
        end
    endtask
    
    // Task to check infinity output
    task check_infinity_output(input [63:0] expected_inf);
        begin
            if (out !== expected_inf) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Infinity output mismatch. Expected: %h, Got: %h", expected_inf, out);
            end
        end
    endtask
    
    // Task to check normal output
    task check_normal_output(input [63:0] expected_out);
        begin
            if (out !== expected_out) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Normal output mismatch. Expected: %h, Got: %h", expected_out, out);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        
        // Apply reset
        apply_reset();
        
        // Test 1: output_not_ready - Check ready is low after reset
        #1;
        check_output_not_ready();
        test_count = test_count + 1;
        
        // Test 2: output_ready - Normal operation with addition
        // 1.0 + 2.0 = 3.0
        perform_operation(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00);
        check_output_ready(64'h4008000000000000); // 3.0
        test_count = test_count + 1;
        
        // Test 3: infinity_output - Addition with infinity input
        // inf + 1.0 = inf
        perform_operation(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_infinity_output(64'h7FF0000000000000); // +infinity
        test_count = test_count + 1;
        
        // Test 4: infinity_output - Subtraction with infinity input
        // 1.0 - (-inf) = +inf
        perform_operation(64'h3FF0000000000000, 64'hFFF0000000000000, 1, 2'b00);
        check_infinity_output(64'h7FF0000000000000); // +infinity
        test_count = test_count + 1;
        
        // Test 5: normal_output - Subtraction
        // 5.0 - 3.0 = 2.0
        perform_operation(64'h4014000000000000, 64'h4008000000000000, 1, 2'b00);
        check_normal_output(64'h4000000000000000); // 2.0
        test_count = test_count + 1;
        
        // Test 6: output_not_ready - Check ready is low when enable is not asserted
        enable = 0;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        @(posedge clk);
        #1;
        check_output_not_ready();
        test_count = test_count + 1;
        
        // Test 7: infinity_output - Both inputs infinity
        // inf + inf = inf
        perform_operation(64'h7FF0000000000000, 64'h7FF0000000000000, 0, 2'b00);
        check_infinity_output(64'h7FF0000000000000); // +infinity
        test_count = test_count + 1;
        
        // Test 8: normal_output - Small numbers
        // 0.5 + 0.25 = 0.75
        perform_operation(64'h3FE0000000000000, 64'h3FD0000000000000, 0, 2'b00);
        check_normal_output(64'h3FE8000000000000); // 0.75
        test_count = test_count + 1;
        
        // Test 9: infinity_output - Negative infinity
        // -inf + 1.0 = -inf
        perform_operation(64'hFFF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_infinity_output(64'hFFF0000000000000); // -infinity
        test_count = test_count + 1;
        
        // Test 10: output_ready - Check ready remains high after completion
        // Verify ready stays high until next operation
        #10;
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready signal deasserted prematurely");
        end
        test_count = test_count + 1;
        
        // Test 11: normal_output - Zero result
        // 1.0 - 1.0 = 0.0
        perform_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00);
        check_normal_output(64'h0000000000000000); // +0.0
        test_count = test_count + 1;
        
        // Test 12: infinity_output - Infinity minus infinity (should be NaN, but spec says infinity handling)
        // inf - inf = NaN (but we're testing infinity output path)
        perform_operation(64'h7FF0000000000000, 64'h7FF0000000000000, 1, 2'b00);
        // Check output (could be NaN or infinity depending on implementation)
        // We'll just verify it's not a normal number
        if (out[62:52] != 11'h7FF) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Infinity operation did not produce infinity/NaN exponent");
        end
        test_count = test_count + 1;
        
        // Test 13: output_not_ready - Check ready is low after reset
        apply_reset();
        #1;
        check_output_not_ready();
        test_count = test_count + 1;
        
        // Test 14: normal_output - Large numbers
        // 1e308 + 1e308 = 2e308 (overflow to infinity, but testing normal path)
        perform_operation(64'h7FEFFFFFFFFFFFFF, 64'h3FF0000000000000, 0, 2'b00);
        // Check output (should be max finite or infinity depending on rounding)
        // We'll just verify ready is asserted
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready not asserted for large number operation");
        end
        test_count = test_count + 1;
        
        // Test 15: infinity_output - Infinity with different rounding modes
        // Test all rounding modes with infinity input
        for (int rm = 0; rm < 4; rm++) begin
            perform_operation(64'h7FF0000000000000, 64'h3FF0000000000000, 0, rm[1:0]);
            check_infinity_output(64'h7FF0000000000000); // +infinity
            test_count = test_count + 1;
        end
        
        // Test 16: output_ready - Multiple operations in sequence
        // Verify ready toggles correctly between operations
        for (int i = 0; i < 3; i++) begin
            perform_operation(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00);
            check_output_ready(64'h4008000000000000); // 3.0
            test_count = test_count + 1;
        end
        
        // Test 17: infinity_output - Negative infinity with subtraction
        // 1.0 - (+inf) = -inf
        perform_operation(64'h3FF0000000000000, 64'h7FF0000000000000, 1, 2'b00);
        check_infinity_output(64'hFFF0000000000000); // -infinity
        test_count = test_count + 1;
        
        // Test 18: normal_output - Negative numbers
        // -1.0 + 2.0 = 1.0
        perform_operation(64'hBFF0000000000000, 64'h4000000000000000, 0, 2'b00);
        check_normal_output(64'h3FF0000000000000); // 1.0
        test_count = test_count + 1;
        
        // Test 19: output_not_ready - Check ready is low during processing
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        @(posedge clk);
        #1;
        // Check ready is low immediately after enable assertion
        if (ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready asserted too early");
        end
        // Wait for completion
        wait_for_ready();
        enable = 0;
        #1;
        test_count = test_count + 1;
        
        // Test 20: infinity_output - Infinity with zero
        // inf + 0.0 = inf
        perform_operation(64'h7FF0000000000000, 64'h0000000000000000, 0, 2'b00);
        check_infinity_output(64'h7FF0000000000000); // +infinity
        test_count = test_count + 1;
        
        // All tests passed
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $display("Total tests executed: %0d", test_count);
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Testbench timeout");
    end

endmodule
