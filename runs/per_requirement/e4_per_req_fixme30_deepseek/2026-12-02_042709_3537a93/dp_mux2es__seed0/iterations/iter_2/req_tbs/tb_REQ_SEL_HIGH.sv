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
    task automatic check_output(input string test_name);
        test_count++;
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL: [REQ_SEL_HIGH] %s - Expected dout=0x%0h, got 0x%0h (in0=0x%0h, in1=0x%0h, sel=%b)", 
                   test_name, expected_dout, dout, in0, in1, sel);
        end
    endtask
    
    // Task to apply stimulus and check
    task automatic apply_test(input logic [SIZE-1:0] a, input logic [SIZE-1:0] b, input logic s, input string test_name);
        in0 = a;
        in1 = b;
        sel = s;
        #10; // Allow combinational logic to settle
        
        // Set expected based on sel
        if (s === 1'b1) begin
            expected_dout = b;
        end else if (s === 1'b0) begin
            expected_dout = a;
        end else begin
            // For x/z sel, check default behavior
            if (a === b) begin
                expected_dout = a;
            end else begin
                expected_dout = {SIZE{1'bx}};
            end
        end
        
        check_output(test_name);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        in0 = '0;
        in1 = '0;
        sel = 0;
        #10;
        
        // Scenario: sel_high - Basic high selection
        $display("Running test: sel_high");
        apply_test(8'h00, 8'hFF, 1'b1, "sel_high basic");
        apply_test(8'hAA, 8'h55, 1'b1, "sel_high basic 2");
        apply_test(8'hFF, 8'h00, 1'b1, "sel_high basic 3");
        
        // Scenario: sel_high_distinct_data - Different data values
        $display("Running test: sel_high_distinct_data");
        apply_test(8'h12, 8'h34, 1'b1, "sel_high distinct 1");
        apply_test(8'hAB, 8'hCD, 1'b1, "sel_high distinct 2");
        apply_test(8'h00, 8'h01, 1'b1, "sel_high distinct 3");
        apply_test(8'hFF, 8'hFE, 1'b1, "sel_high distinct 4");
        apply_test(8'h80, 8'h7F, 1'b1, "sel_high distinct 5");
        
        // Scenario: sel_high_same_data - Same data on both inputs
        $display("Running test: sel_high_same_data");
        apply_test(8'h55, 8'h55, 1'b1, "sel_high same 1");
        apply_test(8'hAA, 8'hAA, 1'b1, "sel_high same 2");
        apply_test(8'h00, 8'h00, 1'b1, "sel_high same 3");
        apply_test(8'hFF, 8'hFF, 1'b1, "sel_high same 4");
        
        // Additional edge cases with sel high
        $display("Running test: sel_high edge cases");
        // All zeros
        apply_test(8'h00, 8'h00, 1'b1, "sel_high all zeros");
        // All ones
        apply_test(8'hFF, 8'hFF, 1'b1, "sel_high all ones");
        // Alternating patterns
        apply_test(8'hAA, 8'h55, 1'b1, "sel_high alternating");
        apply_test(8'h55, 8'hAA, 1'b1, "sel_high alternating 2");
        // Random patterns
        apply_test(8'h3C, 8'hC3, 1'b1, "sel_high random 1");
        apply_test(8'h0F, 8'hF0, 1'b1, "sel_high random 2");
        
        // Verify sel=0 still works correctly (sanity check)
        $display("Running sanity check: sel=0");
        apply_test(8'h12, 8'h34, 1'b0, "sel_low sanity 1");
        apply_test(8'hAB, 8'hCD, 1'b0, "sel_low sanity 2");
        
        // Verify default case with x and z values
        $display("Running test: default case with x/z");
        // Test with sel = x
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'bx;
        #10;
        expected_dout = {SIZE{1'bx}}; // in0 != in1, so x
        check_output("sel=x with different data");
        
        // Test with sel = x and same data
        in0 = 8'h55;
        in1 = 8'h55;
        sel = 1'bx;
        #10;
        expected_dout = 8'h55; // in0 == in1, so output in0
        check_output("sel=x with same data");
        
        // Test with sel = z
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'bz;
        #10;
        expected_dout = {SIZE{1'bx}}; // in0 != in1, so x
        check_output("sel=z with different data");
        
        // Test with sel = z and same data
        in0 = 8'hAA;
        in1 = 8'hAA;
        sel = 1'bz;
        #10;
        expected_dout = 8'hAA; // in0 == in1, so output in0
        check_output("sel=z with same data");
        
        // Final summary
        $display("Total tests executed: %0d", test_count);
        $display("PASS: [REQ_SEL_HIGH]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_SEL_HIGH] Testbench timeout - simulation did not complete");
    end

endmodule
