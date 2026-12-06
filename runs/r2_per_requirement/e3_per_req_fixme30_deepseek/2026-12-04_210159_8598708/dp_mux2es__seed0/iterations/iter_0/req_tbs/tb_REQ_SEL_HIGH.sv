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
    
    // Test stimulus
    initial begin
        // Test 1: sel_high - basic selection with sel=1
        $display("Running test: sel_high");
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high basic");
        
        // Test 2: sel_high_distinct_data - different data values
        $display("Running test: sel_high_distinct_data");
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high distinct data");
        
        // Test 3: sel_high_distinct_data - another set of distinct values
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high distinct data 2");
        
        // Test 4: sel_high_same_data - both inputs equal
        $display("Running test: sel_high_same_data");
        in0 = 8'hAB;
        in1 = 8'hAB;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high same data");
        
        // Test 5: sel_high with all zeros
        in0 = 8'h00;
        in1 = 8'h00;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high all zeros");
        
        // Test 6: sel_high with all ones
        in0 = 8'hFF;
        in1 = 8'hFF;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high all ones");
        
        // Test 7: sel_high with boundary values
        in0 = 8'h01;
        in1 = 8'h80;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high boundary values");
        
        // Test 8: sel_high with random values
        in0 = 8'h3C;
        in1 = 8'hC3;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high random values");
        
        // Test 9: Verify sel=1 always selects in1 regardless of in0
        // Multiple iterations with different data
        for (int i = 0; i < 10; i++) begin
            in0 = $urandom;
            in1 = $urandom;
            sel = 1'b1;
            expected_dout = in1;
            #5;
            check_output($sformatf("sel_high iteration %0d", i));
        end
        
        // Test 10: Verify output changes when in1 changes while sel=1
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
        
        // Test 11: Verify output does not change when in0 changes while sel=1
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
        
        // Test 12: Test with different SIZE parameter (4-bit)
        // Note: We can't easily change SIZE after instantiation, so we test with current SIZE
        // Test with maximum values for current SIZE
        in0 = {SIZE{1'b0}};
        in1 = {SIZE{1'b1}};
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high max values");
        
        // Test 13: Test with alternating bit patterns
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high alternating pattern");
        
        // Test 14: Test with single bit difference
        in0 = 8'h00;
        in1 = 8'h01;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high single bit difference");
        
        // Test 15: Test with MSB difference
        in0 = 8'h00;
        in1 = 8'h80;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high MSB difference");
        
        // Test 16: Test with LSB difference
        in0 = 8'h00;
        in1 = 8'h01;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high LSB difference");
        
        // Test 17: Test with all possible single-bit patterns
        for (int bit = 0; bit < SIZE; bit++) begin
            in0 = 8'h00;
            in1 = (1 << bit);
            sel = 1'b1;
            expected_dout = in1;
            #5;
            check_output($sformatf("sel_high bit %0d set", bit));
        end
        
        // Test 18: Test with all possible single-bit clear patterns
        for (int bit = 0; bit < SIZE; bit++) begin
            in0 = 8'hFF;
            in1 = ~(1 << bit);
            sel = 1'b1;
            expected_dout = in1;
            #5;
            check_output($sformatf("sel_high bit %0d clear", bit));
        end
        
        // Test 19: Test with random data and verify stability
        for (int i = 0; i < 20; i++) begin
            in0 = $urandom;
            in1 = $urandom;
            sel = 1'b1;
            expected_dout = in1;
            #5;
            check_output($sformatf("sel_high random test %0d", i));
            
            // Hold values and verify output remains stable
            #5;
            check_output($sformatf("sel_high random test %0d (stable)", i));
        end
        
        // Test 20: Test with in0 and in1 both having same value but different from zero
        in0 = 8'h5A;
        in1 = 8'h5A;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high same non-zero data");
        
        // Test 21: Test with in0 and in1 both having same value but different from one
        in0 = 8'hA5;
        in1 = 8'hA5;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high same non-one data");
        
        // Test 22: Test with in0 having all ones and in1 having all zeros
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in0=FF, in1=00");
        
        // Test 23: Test with in0 having all zeros and in1 having all ones
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in0=00, in1=FF");
        
        // Test 24: Test with alternating high/low nibbles
        in0 = 8'hF0;
        in1 = 8'h0F;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high alternating nibbles");
        
        // Test 25: Test with alternating low/high nibbles
        in0 = 8'h0F;
        in1 = 8'hF0;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high alternating nibbles reversed");
        
        // Test 26: Test with in1 having value 0x01 and in0 having value 0xFE
        in0 = 8'hFE;
        in1 = 8'h01;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=01, in0=FE");
        
        // Test 27: Test with in1 having value 0x80 and in0 having value 0x7F
        in0 = 8'h7F;
        in1 = 8'h80;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=80, in0=7F");
        
        // Test 28: Test with in1 having value 0x7F and in0 having value 0x80
        in0 = 8'h80;
        in1 = 8'h7F;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=7F, in0=80");
        
        // Test 29: Test with in1 having value 0x55 and in0 having value 0xAA
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=55, in0=AA");
        
        // Test 30: Test with in1 having value 0xAA and in0 having value 0x55
        in0 = 8'h55;
        in1 = 8'hAA;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=AA, in0=55");
        
        // Test 31: Test with in1 having value 0x33 and in0 having value 0xCC
        in0 = 8'hCC;
        in1 = 8'h33;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=33, in0=CC");
        
        // Test 32: Test with in1 having value 0xCC and in0 having value 0x33
        in0 = 8'h33;
        in1 = 8'hCC;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=CC, in0=33");
        
        // Test 33: Test with in1 having value 0x0F and in0 having value 0xF0
        in0 = 8'hF0;
        in1 = 8'h0F;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=0F, in0=F0");
        
        // Test 34: Test with in1 having value 0xF0 and in0 having value 0x0F
        in0 = 8'h0F;
        in1 = 8'hF0;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=F0, in0=0F");
        
        // Test 35: Test with in1 having value 0x3C and in0 having value 0xC3
        in0 = 8'hC3;
        in1 = 8'h3C;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=3C, in0=C3");
        
        // Test 36: Test with in1 having value 0xC3 and in0 having value 0x3C
        in0 = 8'h3C;
        in1 = 8'hC3;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=C3, in0=3C");
        
        // Test 37: Test with in1 having value 0x69 and in0 having value 0x96
        in0 = 8'h96;
        in1 = 8'h69;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=69, in0=96");
        
        // Test 38: Test with in1 having value 0x96 and in0 having value 0x69
        in0 = 8'h69;
        in1 = 8'h96;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=96, in0=69");
        
        // Test 39: Test with in1 having value 0x5A and in0 having value 0xA5
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=5A, in0=A5");
        
        // Test 40: Test with in1 having value 0xA5 and in0 having value 0x5A
        in0 = 8'h5A;
        in1 = 8'hA5;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=A5, in0=5A");
        
        // Test 41: Test with in1 having value 0x01 and in0 having value 0x01 (same)
        in0 = 8'h01;
        in1 = 8'h01;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=01, in0=01 (same)");
        
        // Test 42: Test with in1 having value 0x80 and in0 having value 0x80 (same)
        in0 = 8'h80;
        in1 = 8'h80;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=80, in0=80 (same)");
        
        // Test 43: Test with in1 having value 0xFF and in0 having value 0xFF (same)
        in0 = 8'hFF;
        in1 = 8'hFF;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=FF, in0=FF (same)");
        
        // Test 44: Test with in1 having value 0x00 and in0 having value 0x00 (same)
        in0 = 8'h00;
        in1 = 8'h00;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=00, in0=00 (same)");
        
        // Test 45: Test with in1 having value 0x7F and in0 having value 0x7F (same)
        in0 = 8'h7F;
        in1 = 8'h7F;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=7F, in0=7F (same)");
        
        // Test 46: Test with in1 having value 0x80 and in0 having value 0x80 (same)
        in0 = 8'h80;
        in1 = 8'h80;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=80, in0=80 (same)");
        
        // Test 47: Test with in1 having value 0xFE and in0 having value 0xFE (same)
        in0 = 8'hFE;
        in1 = 8'hFE;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=FE, in0=FE (same)");
        
        // Test 48: Test with in1 having value 0x01 and in0 having value 0x01 (same)
        in0 = 8'h01;
        in1 = 8'h01;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=01, in0=01 (same)");
        
        // Test 49: Test with in1 having value 0x55 and in0 having value 0x55 (same)
        in0 = 8'h55;
        in1 = 8'h55;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=55, in0=55 (same)");
        
        // Test 50: Test with in1 having value 0xAA and in0 having value 0xAA (same)
        in0 = 8'hAA;
        in1 = 8'hAA;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high in1=AA, in0=AA (same)");
        
        // All tests passed
        $display("PASS: [REQ_SEL_HIGH]");
        $finish;
    end

endmodule
