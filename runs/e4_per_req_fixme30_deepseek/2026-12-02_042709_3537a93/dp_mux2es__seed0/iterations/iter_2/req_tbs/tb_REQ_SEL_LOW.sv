`timescale 1ns/1ps

module tb_REQ_SEL_LOW;
    // Parameters
    localparam SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic            sel;
    logic [SIZE-1:0] dout;
    
    // Expected value
    logic [SIZE-1:0] expected_dout;
    
    // Loop variables declared before use
    int i;
    int bit_idx;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task automatic check_output(input string scenario);
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL: [REQ_SEL_LOW] %s mismatch: expected %h, got %h (sel=%b, in0=%h, in1=%h)", 
                   scenario, expected_dout, dout, sel, in0, in1);
        end
    endtask
    
    // Test stimulus
    initial begin
        // Test 1: sel_low - basic selection with sel=0
        $display("Test 1: sel_low - basic selection");
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low basic");
        
        // Test 2: sel_low_distinct_data - different data values
        $display("Test 2: sel_low_distinct_data");
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low distinct data");
        
        // Test 3: sel_low_distinct_data - another set of distinct values
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low distinct data 2");
        
        // Test 4: sel_low_same_data - both inputs same
        $display("Test 3: sel_low_same_data");
        in0 = 8'hAB;
        in1 = 8'hAB;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low same data");
        
        // Test 5: sel_low_same_data - both inputs same (different value)
        in0 = 8'h00;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low same data 2");
        
        // Test 6: sel_low - boundary values
        $display("Test 4: sel_low - boundary values");
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low boundary min");
        
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low boundary max");
        
        // Test 7: sel_low - random values
        $display("Test 5: sel_low - random values");
        for (i = 0; i < 10; i++) begin
            in0 = $random;
            in1 = $random;
            sel = 1'b0;
            expected_dout = in0;
            #10;
            check_output("sel_low random");
        end
        
        // Test 8: sel_low - verify in1 changes don't affect output
        $display("Test 6: sel_low - in1 changes don't affect output");
        in0 = 8'h55;
        in1 = 8'hAA;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low initial");
        
        // Change in1 while sel=0
        in1 = 8'hFF;
        #10;
        check_output("sel_low after in1 change");
        
        // Change in1 again
        in1 = 8'h00;
        #10;
        check_output("sel_low after in1 change 2");
        
        // Test 9: sel_low - verify in0 changes are reflected
        $display("Test 7: sel_low - in0 changes are reflected");
        in0 = 8'h11;
        in1 = 8'h22;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low in0 change initial");
        
        in0 = 8'h33;
        expected_dout = in0;
        #10;
        check_output("sel_low in0 change 1");
        
        in0 = 8'h44;
        expected_dout = in0;
        #10;
        check_output("sel_low in0 change 2");
        
        // Test 10: sel_low - with all possible single-bit patterns
        $display("Test 8: sel_low - single-bit patterns");
        for (bit_idx = 0; bit_idx < SIZE; bit_idx++) begin
            in0 = (1 << bit_idx);
            in1 = ~in0;
            sel = 1'b0;
            expected_dout = in0;
            #10;
            check_output("sel_low single bit");
        end
        
        // All tests passed
        $display("PASS: [REQ_SEL_LOW]");
        $finish;
    end
    
    // Monitor for X/Z on sel
    always @(sel) begin
        if (sel !== 1'b0 && sel !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SEL_LOW] sel has non-binary value %b", sel);
        end
    end
    
endmodule
