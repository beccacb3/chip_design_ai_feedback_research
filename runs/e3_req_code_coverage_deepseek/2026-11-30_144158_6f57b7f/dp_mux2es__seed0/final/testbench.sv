`timescale 1ns/1ps

module tb_dp_mux2es;

    // Testbench parameters
    parameter int WIDTH = 8;
    
    // DUT signals
    logic [WIDTH-1:0] in0, in1;
    logic             sel;
    logic [WIDTH-1:0] dout;
    
    // Expected output
    logic [WIDTH-1:0] expected_dout;
    
    // Test counter
    int test_count = 0;
    
    // Instantiate DUT
    dp_mux2es #(.SIZE(WIDTH)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task automatic check_output(input string test_name, input [WIDTH-1:0] expected);
        begin
            test_count++;
            #1; // Small delay for combinational logic to settle
            if (dout !== expected) begin
                $fatal(1, "[%s] FAIL: %s - Expected: %h, Got: %h", 
                       test_name, test_name, expected, dout);
            end
        end
    endtask
    
    // Task to run a test case
    task automatic run_test(input string test_name, 
                           input [WIDTH-1:0] a, 
                           input [WIDTH-1:0] b, 
                           input logic s,
                           input [WIDTH-1:0] expected);
        begin
            in0 = a;
            in1 = b;
            sel = s;
            #1; // Setup time
            check_output(test_name, expected);
        end
    endtask
    
    // Initial block for test sequence
    initial begin
        // Initialize signals
        in0 = '0;
        in1 = '0;
        sel = 1'b0;
        #10;
        
        // ============ [REQ_SEL_HIGH] Tests ============
        // Test sel_high: sel=1, in0=0, in1=0
        run_test("REQ_SEL_HIGH_sel_high", 8'h00, 8'h00, 1'b1, 8'h00);
        
        // Test sel_high_distinct_data: sel=1, in0=0xAA, in1=0x55
        run_test("REQ_SEL_HIGH_distinct", 8'hAA, 8'h55, 1'b1, 8'h55);
        
        // Test sel_high_same_data: sel=1, in0=0x3C, in1=0x3C
        run_test("REQ_SEL_HIGH_same", 8'h3C, 8'h3C, 1'b1, 8'h3C);
        
        // ============ [REQ_SEL_LOW] Tests ============
        // Test sel_low: sel=0, in0=0, in1=0
        run_test("REQ_SEL_LOW_sel_low", 8'h00, 8'h00, 1'b0, 8'h00);
        
        // Test sel_low_distinct_data: sel=0, in0=0x55, in1=0xAA
        run_test("REQ_SEL_LOW_distinct", 8'h55, 8'hAA, 1'b0, 8'h55);
        
        // Test sel_low_same_data: sel=0, in0=0x3C, in1=0x3C
        run_test("REQ_SEL_LOW_same", 8'h3C, 8'h3C, 1'b0, 8'h3C);
        
        // ============ [REQ_DEFAULT_EQUAL_INPUTS] Tests ============
        // Test default_sel_equal_inputs: sel=1'bx, in0=in1=0x5A
        run_test("REQ_DEFAULT_EQUAL_sel_x", 8'h5A, 8'h5A, 1'bx, 8'h5A);
        
        // Test default_sel_x_equal_inputs: sel=1'bx, in0=in1=0xA5
        run_test("REQ_DEFAULT_EQUAL_sel_x2", 8'hA5, 8'hA5, 1'bx, 8'hA5);
        
        // Test default_sel_z_equal_inputs: sel=1'bz, in0=in1=0x0F
        run_test("REQ_DEFAULT_EQUAL_sel_z", 8'h0F, 8'h0F, 1'bz, 8'h0F);
        
        // ============ [REQ_DEFAULT_UNEQUAL_INPUTS] Tests ============
        // Test default_sel_unequal_inputs: sel=1'bx, in0=0xAA, in1=0x55
        run_test("REQ_DEFAULT_UNEQUAL_sel_x", 8'hAA, 8'h55, 1'bx, {WIDTH{1'bx}});
        
        // Test default_sel_x_unequal_inputs: sel=1'bx, in0=0x12, in1=0x34
        run_test("REQ_DEFAULT_UNEQUAL_sel_x2", 8'h12, 8'h34, 1'bx, {WIDTH{1'bx}});
        
        // Test default_sel_z_unequal_inputs: sel=1'bz, in0=0xDE, in1=0xAD
        run_test("REQ_DEFAULT_UNEQUAL_sel_z", 8'hDE, 8'hAD, 1'bz, {WIDTH{1'bx}});
        
        // ============ Additional Edge Cases ============
        // Test with all ones
        run_test("REQ_SEL_HIGH_all_ones", 8'hFF, 8'hFF, 1'b1, 8'hFF);
        run_test("REQ_SEL_LOW_all_ones", 8'hFF, 8'hFF, 1'b0, 8'hFF);
        
        // Test with alternating patterns
        run_test("REQ_SEL_HIGH_alternating", 8'hAA, 8'h55, 1'b1, 8'h55);
        run_test("REQ_SEL_LOW_alternating", 8'h55, 8'hAA, 1'b0, 8'h55);
        
        // Test default with equal inputs at boundaries
        run_test("REQ_DEFAULT_EQUAL_boundary", 8'h00, 8'h00, 1'bx, 8'h00);
        run_test("REQ_DEFAULT_EQUAL_boundary_ff", 8'hFF, 8'hFF, 1'bz, 8'hFF);
        
        // Test default with unequal inputs at boundaries
        run_test("REQ_DEFAULT_UNEQUAL_boundary", 8'h00, 8'hFF, 1'bx, {WIDTH{1'bx}});
        run_test("REQ_DEFAULT_UNEQUAL_boundary2", 8'hFF, 8'h00, 1'bz, {WIDTH{1'bx}});
        
        // ============ Test with different data widths ============
        // Note: We're using WIDTH=8 for all tests, but the parameter is tested
        // through the DUT instantiation. Additional width testing would require
        // separate DUT instances.
        
        // ============ Summary ============
        $display("ALL TESTS PASSED");
        $display("Total tests executed: %0d", test_count);
        $finish;
    end
    
    // Monitor for unexpected X/Z on output when sel is valid
    always @(dout) begin
        if ((sel === 1'b0 || sel === 1'b1) && (dout === {WIDTH{1'bx}})) begin
            $fatal(1, "[REQ_SEL_VALID] FAIL: Output is X when sel is valid");
        end
    end

endmodule
