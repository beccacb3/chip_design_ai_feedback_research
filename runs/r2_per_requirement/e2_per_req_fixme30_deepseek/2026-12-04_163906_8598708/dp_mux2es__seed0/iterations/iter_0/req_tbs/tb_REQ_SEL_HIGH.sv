`timescale 1ns/1ps

module tb_REQ_SEL_HIGH;
    // Parameters
    localparam int WIDTH = 8;
    
    // DUT signals
    logic [WIDTH-1:0] in0;
    logic [WIDTH-1:0] in1;
    logic             sel;
    logic [WIDTH-1:0] dout;
    
    // Expected output
    logic [WIDTH-1:0] expected_dout;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(WIDTH)) dut (
        .dout (dout),
        .in0  (in0),
        .in1  (in1),
        .sel  (sel)
    );
    
    // Task to check output
    task automatic check_output(input string scenario);
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL: [REQ_SEL_HIGH] %s - dout = %h, expected = %h (sel=%b, in0=%h, in1=%h)", 
                   scenario, dout, expected_dout, sel, in0, in1);
        end
    endtask
    
    // Task to apply stimulus and check
    task automatic apply_and_check(
        input logic [WIDTH-1:0] a,
        input logic [WIDTH-1:0] b,
        input logic             s,
        input string            scenario
    );
        begin
            in0 = a;
            in1 = b;
            sel = s;
            #1; // Allow combinational logic to settle
            
            // Compute expected value
            if (s === 1'b1) begin
                expected_dout = b;
            end else begin
                expected_dout = a;
            end
            
            check_output(scenario);
        end
    endtask
    
    // Initial block for test sequence
    initial begin
        // Test 1: sel_high - basic selection with sel=1
        $display("Running test: sel_high");
        apply_and_check(8'h00, 8'hFF, 1'b1, "sel_high");
        
        // Test 2: sel_high_distinct_data - different data values
        $display("Running test: sel_high_distinct_data");
        apply_and_check(8'hAA, 8'h55, 1'b1, "sel_high_distinct_data");
        apply_and_check(8'hF0, 8'h0F, 1'b1, "sel_high_distinct_data");
        apply_and_check(8'h12, 8'h34, 1'b1, "sel_high_distinct_data");
        
        // Test 3: sel_high_same_data - identical data values
        $display("Running test: sel_high_same_data");
        apply_and_check(8'hAB, 8'hAB, 1'b1, "sel_high_same_data");
        apply_and_check(8'h00, 8'h00, 1'b1, "sel_high_same_data");
        apply_and_check(8'hFF, 8'hFF, 1'b1, "sel_high_same_data");
        
        // Additional edge cases with sel=1
        $display("Running additional edge cases");
        // All zeros
        apply_and_check(8'h00, 8'h00, 1'b1, "all_zeros");
        // All ones
        apply_and_check(8'hFF, 8'hFF, 1'b1, "all_ones");
        // Alternating patterns
        apply_and_check(8'h55, 8'hAA, 1'b1, "alternating_patterns");
        // Random values
        apply_and_check(8'h3C, 8'hC3, 1'b1, "random_values");
        
        // Verify that sel=0 still works correctly (sanity check)
        $display("Running sanity check with sel=0");
        apply_and_check(8'hDE, 8'hAD, 1'b0, "sanity_sel0");
        
        // All tests passed
        $display("PASS: [REQ_SEL_HIGH]");
        $finish;
    end

endmodule
