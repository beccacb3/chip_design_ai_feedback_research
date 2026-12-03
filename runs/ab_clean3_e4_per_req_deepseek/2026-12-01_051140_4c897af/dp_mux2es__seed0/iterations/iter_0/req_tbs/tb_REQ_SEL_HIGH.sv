`timescale 1ns/1ps

module tb_REQ_SEL_HIGH;
    // Parameters
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic            sel;
    logic [SIZE-1:0] dout;
    
    // Expected output
    logic [SIZE-1:0] expected_dout;
    
    // Test counter
    int test_count = 0;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task automatic check_output(input string scenario);
        begin
            test_count++;
            if (dout !== expected_dout) begin
                $fatal(1, "FAIL: [REQ_SEL_HIGH] %s: Expected dout = %0h, got %0h (sel=%b, in0=%0h, in1=%0h)", 
                       scenario, expected_dout, dout, sel, in0, in1);
            end
        end
    endtask
    
    // Task to apply stimulus and check
    task automatic apply_and_check(input logic [SIZE-1:0] a, 
                                   input logic [SIZE-1:0] b,
                                   input logic            s,
                                   input string           scenario);
        begin
            in0 = a;
            in1 = b;
            sel = s;
            #1; // Allow combinational logic to settle
            
            // Set expected value based on sel
            if (s === 1'b1) begin
                expected_dout = b;
            end
            else if (s === 1'b0) begin
                expected_dout = a;
            end
            else begin
                // For X/Z sel, check default behavior
                if (a === b) begin
                    expected_dout = a;
                end
                else begin
                    expected_dout = {SIZE{1'bx}};
                end
            end
            
            check_output(scenario);
        end
    endtask
    
    // Initial block for test sequence
    initial begin
        // Initialize inputs
        in0 = '0;
        in1 = '0;
        sel = 1'b0;
        #1;
        
        // Test 1: sel_high - Basic selection with sel=1
        $display("Test 1: sel_high - Basic selection");
        apply_and_check(8'h00, 8'hFF, 1'b1, "sel_high basic");
        
        // Test 2: sel_high - Different data values
        $display("Test 2: sel_high_distinct_data - Different data values");
        apply_and_check(8'hAA, 8'h55, 1'b1, "sel_high distinct data");
        apply_and_check(8'hFF, 8'h00, 1'b1, "sel_high distinct data 2");
        apply_and_check(8'h12, 8'h34, 1'b1, "sel_high distinct data 3");
        
        // Test 3: sel_high_same_data - Same data on both inputs
        $display("Test 3: sel_high_same_data - Same data on both inputs");
        apply_and_check(8'hAB, 8'hAB, 1'b1, "sel_high same data");
        apply_and_check(8'h00, 8'h00, 1'b1, "sel_high same data zero");
        apply_and_check(8'hFF, 8'hFF, 1'b1, "sel_high same data max");
        
        // Test 4: Boundary values
        $display("Test 4: Boundary values with sel=1");
        apply_and_check(8'h00, 8'h00, 1'b1, "sel_high boundary zero");
        apply_and_check(8'hFF, 8'hFF, 1'b1, "sel_high boundary max");
        apply_and_check(8'h00, 8'hFF, 1'b1, "sel_high boundary min/max");
        apply_and_check(8'hFF, 8'h00, 1'b1, "sel_high boundary max/min");
        
        // Test 5: Random values
        $display("Test 5: Random values with sel=1");
        for (int i = 0; i < 10; i++) begin
            logic [SIZE-1:0] rand_a, rand_b;
            rand_a = $urandom;
            rand_b = $urandom;
            apply_and_check(rand_a, rand_b, 1'b1, "sel_high random");
        end
        
        // Test 6: Verify sel=0 still works (sanity check)
        $display("Test 6: Sanity check sel=0");
        apply_and_check(8'h11, 8'h22, 1'b0, "sel_low sanity");
        
        // Test 7: Verify X/Z handling in default case
        $display("Test 7: X/Z handling");
        // When sel is X and inputs differ, output should be X
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'bx;
        #1;
        if (dout !== {SIZE{1'bx}}) begin
            $fatal(1, "FAIL: [REQ_SEL_HIGH] X sel with different inputs: Expected X, got %0h", dout);
        end
        test_count++;
        
        // When sel is X and inputs are same, output should be that value
        in0 = 8'h55;
        in1 = 8'h55;
        sel = 1'bx;
        #1;
        if (dout !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_SEL_HIGH] X sel with same inputs: Expected 0x55, got %0h", dout);
        end
        test_count++;
        
        // When sel is Z and inputs differ, output should be X
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'bz;
        #1;
        if (dout !== {SIZE{1'bx}}) begin
            $fatal(1, "FAIL: [REQ_SEL_HIGH] Z sel with different inputs: Expected X, got %0h", dout);
        end
        test_count++;
        
        // When sel is Z and inputs are same, output should be that value
        in0 = 8'hAA;
        in1 = 8'hAA;
        sel = 1'bz;
        #1;
        if (dout !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_SEL_HIGH] Z sel with same inputs: Expected 0xAA, got %0h", dout);
        end
        test_count++;
        
        // Test 8: Verify all bits of output for sel=1
        $display("Test 8: All bits verification with sel=1");
        for (int i = 0; i < SIZE; i++) begin
            logic [SIZE-1:0] test_val;
            test_val = (1 << i);
            apply_and_check(8'h00, test_val, 1'b1, "sel_high single bit");
        end
        
        // Test 9: Alternating patterns
        $display("Test 9: Alternating patterns with sel=1");
        apply_and_check(8'hAA, 8'h55, 1'b1, "sel_high alternating");
        apply_and_check(8'h55, 8'hAA, 1'b1, "sel_high alternating reverse");
        apply_and_check(8'hF0, 8'h0F, 1'b1, "sel_high nibble swap");
        
        // Test 10: Verify output stability with multiple changes
        $display("Test 10: Output stability with sel=1");
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b1;
        #1;
        expected_dout = 8'hFF;
        check_output("sel_high stability");
        
        // Change in0, output should remain in1
        in0 = 8'h11;
        #1;
        check_output("sel_high in0 change");
        
        // Change in1, output should follow
        in1 = 8'h22;
        #1;
        expected_dout = 8'h22;
        check_output("sel_high in1 change");
        
        // Change both, output should follow in1
        in0 = 8'h33;
        in1 = 8'h44;
        #1;
        expected_dout = 8'h44;
        check_output("sel_high both change");
        
        // Test 11: Verify with different SIZE parameter
        $display("Test 11: Different SIZE parameter check");
        // This test uses the default SIZE=1 instance implicitly
        // We'll test with the current SIZE=8 instance
        apply_and_check(8'h01, 8'h80, 1'b1, "sel_high MSB test");
        
        // Summary
        $display("Total checks performed: %0d", test_count);
        $display("PASS: [REQ_SEL_HIGH]");
        $finish;
    end

endmodule
