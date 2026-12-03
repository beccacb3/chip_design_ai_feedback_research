module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic sel;
    logic [SIZE-1:0] dout;
    
    // Expected output
    logic [SIZE-1:0] expected_dout;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task check_output(input string scenario);
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s: dout = %h, expected = %h", 
                   scenario, dout, expected_dout);
        end
    endtask
    
    // Task to run a test scenario
    task run_scenario(input string scenario, input logic sel_value);
        // Set unequal inputs
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = sel_value;
        
        // Expected output for undefined sel with unequal inputs is all X's
        expected_dout = {SIZE{1'bx}};
        
        // Wait for combinational logic to settle
        #1;
        
        // Check output
        check_output(scenario);
    endtask
    
    initial begin
        // Test 1: default_sel_unequal_inputs - sel = 2'b10 (undefined for 1-bit)
        // Since sel is 1-bit, we can only test 1'b0, 1'b1, 1'bx, 1'bz
        // For 1-bit sel, undefined states are x and z
        
        // Test 2: default_sel_x_unequal_inputs - sel = 1'bx
        run_scenario("default_sel_x_unequal_inputs", 1'bx);
        
        // Test 3: default_sel_z_unequal_inputs - sel = 1'bz
        run_scenario("default_sel_z_unequal_inputs", 1'bz);
        
        // Additional test: verify normal operation still works
        // sel = 0 selects in0
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = 1'b0;
        expected_dout = in0;
        #1;
        check_output("sel=0 normal operation");
        
        // sel = 1 selects in1
        sel = 1'b1;
        expected_dout = in1;
        #1;
        check_output("sel=1 normal operation");
        
        // Test with different unequal values
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'bx;
        expected_dout = {SIZE{1'bx}};
        #1;
        check_output("default_sel_x_unequal_inputs_FF_00");
        
        sel = 1'bz;
        #1;
        check_output("default_sel_z_unequal_inputs_FF_00");
        
        // Test with all bits different
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'bx;
        expected_dout = {SIZE{1'bx}};
        #1;
        check_output("default_sel_x_unequal_inputs_AA_55");
        
        sel = 1'bz;
        #1;
        check_output("default_sel_z_unequal_inputs_AA_55");
        
        // Test with SIZE=1 to verify parameterization
        // Note: We're using SIZE=8 for this testbench, but the DUT parameter is tested
        // through the instantiation. The behavior should be consistent.
        
        $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
        $finish;
    end
    
    // Monitor for debugging (optional)
    initial begin
        $monitor("Time=%0t sel=%b in0=%h in1=%h dout=%h", 
                 $time, sel, in0, in1, dout);
    end

endmodule
