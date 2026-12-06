`timescale 1ns/1ps

module tb_REQ_SEL_HIGH;
    // Parameters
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
    task check_output(input string test_name);
        begin
            if (dout !== expected_dout) begin
                $fatal(1, "FAIL: [REQ_SEL_HIGH] %s: Expected dout=0x%0h, got 0x%0h (sel=%b, in0=0x%0h, in1=0x%0h)", 
                       test_name, expected_dout, dout, sel, in0, in1);
            end
        end
    endtask
    
    // Task to run a single test with sel=1
    task run_sel_high_test(input string test_name, input [SIZE-1:0] test_in0, input [SIZE-1:0] test_in1);
        begin
            in0 = test_in0;
            in1 = test_in1;
            sel = 1'b1;
            expected_dout = test_in1;
            #10;
            check_output(test_name);
        end
    endtask
    
    // Test stimulus
    initial begin
        string test_name;
        
        // Test 1: sel_high - basic selection with sel=1
        $display("Running test: sel_high");
        run_sel_high_test("sel_high basic", 8'hAA, 8'h55);
        
        // Test 2: sel_high_distinct_data - different data values
        $display("Running test: sel_high_distinct_data");
        run_sel_high_test("sel_high distinct data", 8'h00, 8'hFF);
        run_sel_high_test("sel_high distinct data 2", 8'h12, 8'h34);
        
        // Test 3: sel_high_same_data - both inputs equal
        $display("Running test: sel_high_same_data");
        run_sel_high_test("sel_high same data", 8'hAB, 8'hAB);
        run_sel_high_test("sel_high all zeros", 8'h00, 8'h00);
        run_sel_high_test("sel_high all ones", 8'hFF, 8'hFF);
        
        // Test 4: Boundary and edge cases
        $display("Running test: boundary cases");
        run_sel_high_test("sel_high boundary values", 8'h01, 8'h80);
        run_sel_high_test("sel_high single bit difference", 8'h00, 8'h01);
        run_sel_high_test("sel_high MSB difference", 8'h00, 8'h80);
        run_sel_high_test("sel_high LSB difference", 8'h00, 8'h01);
        
        // Test 5: Random values with sel=1
        $display("Running test: random values");
        for (int i = 0; i < 10; i++) begin
            test_name = {"sel_high random iteration ", $sformatf("%0d", i)};
            run_sel_high_test(test_name, $urandom, $urandom);
        end
        
        // Test 6: Verify output changes when in1 changes while sel=1
        $display("Running test: in1 changes");
        in0 = 8'h00;
        in1 = 8'h11;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high before in1 change");
        
        in1 = 8'h22;
        expected_dout = in1;
        #10;
        check_output("sel_high after in1 change");
        
        in1 = 8'h33;
        expected_dout = in1;
        #10;
        check_output("sel_high after second in1 change");
        
        // Test 7: Verify output does not change when in0 changes while sel=1
        $display("Running test: in0 changes");
        in0 = 8'h00;
        in1 = 8'h44;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high before in0 change");
        
        in0 = 8'hFF;
        expected_dout = in1;  // Should still be in1
        #10;
        check_output("sel_high after in0 change");
        
        // Test 8: All single-bit patterns
        $display("Running test: single-bit patterns");
        for (int bit = 0; bit < SIZE; bit++) begin
            test_name = {"sel_high bit ", $sformatf("%0d", bit), " set"};
            run_sel_high_test(test_name, 8'h00, (1 << bit));
        end
        
        for (int bit = 0; bit < SIZE; bit++) begin
            test_name = {"sel_high bit ", $sformatf("%0d", bit), " clear"};
            run_sel_high_test(test_name, 8'hFF, ~(1 << bit));
        end
        
        // Test 9: Stability check with random values
        $display("Running test: stability check");
        for (int i = 0; i < 10; i++) begin
            test_name = {"sel_high stability test ", $sformatf("%0d", i)};
            run_sel_high_test(test_name, $urandom, $urandom);
            #5;
            check_output(test_name);
        end
        
        // Test 10: Specific value combinations
        $display("Running test: specific combinations");
        run_sel_high_test("sel_high in0=FF, in1=00", 8'hFF, 8'h00);
        run_sel_high_test("sel_high in0=00, in1=FF", 8'h00, 8'hFF);
        run_sel_high_test("sel_high alternating nibbles", 8'hF0, 8'h0F);
        run_sel_high_test("sel_high alternating nibbles reversed", 8'h0F, 8'hF0);
        run_sel_high_test("sel_high in1=01, in0=FE", 8'hFE, 8'h01);
        run_sel_high_test("sel_high in1=80, in0=7F", 8'h7F, 8'h80);
        run_sel_high_test("sel_high in1=7F, in0=80", 8'h80, 8'h7F);
        run_sel_high_test("sel_high in1=55, in0=AA", 8'hAA, 8'h55);
        run_sel_high_test("sel_high in1=AA, in0=55", 8'h55, 8'hAA);
        run_sel_high_test("sel_high in1=33, in0=CC", 8'hCC, 8'h33);
        run_sel_high_test("sel_high in1=CC, in0=33", 8'h33, 8'hCC);
        run_sel_high_test("sel_high in1=0F, in0=F0", 8'hF0, 8'h0F);
        run_sel_high_test("sel_high in1=F0, in0=0F", 8'h0F, 8'hF0);
        run_sel_high_test("sel_high in1=3C, in0=C3", 8'hC3, 8'h3C);
        run_sel_high_test("sel_high in1=C3, in0=3C", 8'h3C, 8'hC3);
        run_sel_high_test("sel_high in1=69, in0=96", 8'h96, 8'h69);
        run_sel_high_test("sel_high in1=96, in0=69", 8'h69, 8'h96);
        run_sel_high_test("sel_high in1=5A, in0=A5", 8'hA5, 8'h5A);
        run_sel_high_test("sel_high in1=A5, in0=5A", 8'h5A, 8'hA5);
        
        // Test 11: Same value combinations
        $display("Running test: same value combinations");
        run_sel_high_test("sel_high same 01", 8'h01, 8'h01);
        run_sel_high_test("sel_high same 80", 8'h80, 8'h80);
        run_sel_high_test("sel_high same FF", 8'hFF, 8'hFF);
        run_sel_high_test("sel_high same 00", 8'h00, 8'h00);
        run_sel_high_test("sel_high same 7F", 8'h7F, 8'h7F);
        run_sel_high_test("sel_high same FE", 8'hFE, 8'hFE);
        run_sel_high_test("sel_high same 55", 8'h55, 8'h55);
        run_sel_high_test("sel_high same AA", 8'hAA, 8'hAA);
        
        // All tests passed
        $display("PASS: [REQ_SEL_HIGH]");
        $finish;
    end

endmodule
