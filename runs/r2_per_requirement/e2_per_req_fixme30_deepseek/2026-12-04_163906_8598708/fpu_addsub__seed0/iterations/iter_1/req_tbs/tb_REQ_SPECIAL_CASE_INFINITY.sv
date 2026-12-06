module tb_REQ_SPECIAL_CASE_INFINITY;
    // DUT interface signals
    logic clk;
    logic rst;
    logic enable;
    logic fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    integer test_count = 0;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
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
    
    // Task to apply reset and wait for ready
    task apply_reset();
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        @(posedge clk);
        #1;
        rst = 0;
        // Wait for ready to be asserted after reset
        wait(ready);
        @(negedge clk);
        #1;
    endtask
    
    // Task to send a transaction and wait for ready
    task send_transaction(input logic [63:0] a, b, input logic op, input logic [1:0] rm);
        begin
            // Wait for ready to be low before starting new transaction
            // After reset, ready should be high, so first wait for it to go low
            // if it's already high from previous transaction
            if (ready) begin
                // Wait for ready to go low (indicating previous transaction done)
                // This handles the case after reset where ready is high
                // We need to wait for a new transaction to be accepted
                // For the first transaction after reset, ready is high and we can proceed
                // For subsequent transactions, we need to wait for ready to go low
                // after enabling
                @(negedge clk);
                enable = 1;
                @(posedge clk);
                #1;
                enable = 0;
                // Wait for ready to go low (processing started)
                wait(!ready);
            end
            
            // Now send the new transaction
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = rm;
            enable = 1;
            @(posedge clk);
            #1;
            enable = 0;
            // Wait for ready
            wait(ready);
            @(negedge clk);
            #1;
        end
    endtask
    
    // Helper function to check if a value is infinity
    function automatic logic is_infinity(input logic [63:0] val);
        return (val[62:52] == 11'h7FF) && (val[51:0] == 52'h0);
    endfunction
    
    // Helper function to check if a value is NaN
    function automatic logic is_nan(input logic [63:0] val);
        return (val[62:52] == 11'h7FF) && (val[51:0] != 52'h0);
    endfunction
    
    // Task to check infinity result
    task check_infinity_result(input logic [63:0] expected_out, input string test_name);
        begin
            if (!is_infinity(out)) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected infinity, got %h", test_name, out);
            end
            if (out[63] != expected_out[63]) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Sign mismatch. Expected %b, got %b", test_name, expected_out[63], out[63]);
            end
            if (out[62:52] != 11'h7FF) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Exponent mismatch. Expected 7FF, got %h", test_name, out[62:52]);
            end
            if (out[51:0] != 52'h0) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Mantissa mismatch. Expected 0, got %h", test_name, out[51:0]);
            end
            test_count++;
        end
    endtask
    
    // Task to check NaN result
    task check_nan_result(input string test_name);
        begin
            if (!is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected NaN, got %h", test_name, out);
            end
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        apply_reset();
        
        // Test 1: opa_infinity - opa is +infinity, opb is normal number
        $display("Test 1: opa_infinity - opa is +infinity");
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "opa_infinity");
        
        // Test 2: opa_infinity - opa is -infinity
        $display("Test 2: opa_infinity - opa is -infinity");
        send_transaction(64'hFFF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_infinity_result(64'hFFF0000000000000, "opa_infinity_negative");
        
        // Test 3: opb_infinity - opb is +infinity
        $display("Test 3: opb_infinity - opb is +infinity");
        send_transaction(64'h3FF0000000000000, 64'h7FF0000000000000, 0, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "opb_infinity");
        
        // Test 4: opb_infinity - opb is -infinity
        $display("Test 4: opb_infinity - opb is -infinity");
        send_transaction(64'h3FF0000000000000, 64'hFFF0000000000000, 0, 2'b00);
        check_infinity_result(64'hFFF0000000000000, "opb_infinity_negative");
        
        // Test 5: both_infinity - both operands are +infinity
        $display("Test 5: both_infinity - both operands are +infinity");
        send_transaction(64'h7FF0000000000000, 64'h7FF0000000000000, 0, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "both_infinity_positive");
        
        // Test 6: both_infinity - both operands are -infinity
        $display("Test 6: both_infinity - both operands are -infinity");
        send_transaction(64'hFFF0000000000000, 64'hFFF0000000000000, 0, 2'b00);
        check_infinity_result(64'hFFF0000000000000, "both_infinity_negative");
        
        // Test 7: both_infinity - +infinity + -infinity should be NaN
        $display("Test 7: both_infinity - +infinity + -infinity");
        send_transaction(64'h7FF0000000000000, 64'hFFF0000000000000, 0, 2'b00);
        check_nan_result("infinity_plus_negative_infinity");
        
        // Test 8: infinity_result_ready - check ready signal timing
        $display("Test 8: infinity_result_ready - check ready signal");
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: ready not asserted after operation");
        end
        test_count++;
        
        // Test 9: opa_nan_encoding - opa is NaN
        $display("Test 9: opa_nan_encoding - opa is NaN");
        send_transaction(64'h7FF8000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_nan_result("opa_nan");
        
        // Test 10: opa_nan_encoding - opa is signaling NaN
        $display("Test 10: opa_nan_encoding - opa is signaling NaN");
        send_transaction(64'h7FF0000000000001, 64'h3FF0000000000000, 0, 2'b00);
        check_nan_result("opa_signaling_nan");
        
        // Test 11: opb_nan_encoding - opb is NaN
        $display("Test 11: opb_nan_encoding - opb is NaN");
        send_transaction(64'h3FF0000000000000, 64'h7FF8000000000000, 0, 2'b00);
        check_nan_result("opb_nan");
        
        // Test 12: opb_nan_encoding - opb is signaling NaN
        $display("Test 12: opb_nan_encoding - opb is signaling NaN");
        send_transaction(64'h3FF0000000000000, 64'h7FF0000000000001, 0, 2'b00);
        check_nan_result("opb_signaling_nan");
        
        // Test 13: infinity with subtraction operation
        $display("Test 13: infinity with subtraction operation");
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 1, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "infinity_subtraction");
        
        // Test 14: infinity with different rounding modes
        $display("Test 14: infinity with different rounding modes");
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b01);
        check_infinity_result(64'h7FF0000000000000, "infinity_round_zero");
        
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b10);
        check_infinity_result(64'h7FF0000000000000, "infinity_round_posinf");
        
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b11);
        check_infinity_result(64'h7FF0000000000000, "infinity_round_neginf");
        
        // Test 15: infinity with negative normal number
        $display("Test 15: infinity with negative normal number");
        send_transaction(64'h7FF0000000000000, 64'hBFF0000000000000, 0, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "infinity_plus_negative");
        
        // Test 16: infinity with zero
        $display("Test 16: infinity with zero");
        send_transaction(64'h7FF0000000000000, 64'h0, 0, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "infinity_plus_zero");
        
        // Test 17: infinity with subnormal number
        $display("Test 17: infinity with subnormal number");
        send_transaction(64'h7FF0000000000000, 64'h0000000000000001, 0, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "infinity_plus_subnormal");
        
        // Test 18: infinity with infinity in different signs
        $display("Test 18: infinity with infinity in different signs");
        send_transaction(64'h7FF0000000000000, 64'hFFF0000000000000, 1, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "infinity_minus_negative_infinity");
        
        send_transaction(64'hFFF0000000000000, 64'h7FF0000000000000, 1, 2'b00);
        check_infinity_result(64'hFFF0000000000000, "negative_infinity_minus_infinity");
        
        // Test 19: NaN with infinity
        $display("Test 19: NaN with infinity");
        send_transaction(64'h7FF8000000000000, 64'h7FF0000000000000, 0, 2'b00);
        check_nan_result("nan_plus_infinity");
        
        send_transaction(64'h7FF0000000000000, 64'h7FF8000000000000, 0, 2'b00);
        check_nan_result("infinity_plus_nan");
        
        // Test 20: Verify ready goes low after new transaction starts
        $display("Test 20: ready goes low after new transaction");
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        @(negedge clk);
        enable = 1;
        @(posedge clk);
        #1;
        // Wait a few cycles for pipeline to process
        repeat (5) @(posedge clk);
        #1;
        if (ready) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] ready should be low during processing");
        end
        enable = 0;
        wait(ready);
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_SPECIAL_CASE_INFINITY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Testbench timeout");
    end

endmodule
