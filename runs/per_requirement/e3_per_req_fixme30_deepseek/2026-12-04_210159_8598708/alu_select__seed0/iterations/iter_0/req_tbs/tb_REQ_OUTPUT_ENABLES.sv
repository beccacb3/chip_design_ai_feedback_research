`timescale 1ns/1ps

module tb_REQ_OUTPUT_ENABLES;
    // DUT signals
    reg ctl_alu_oe;
    reg ctl_alu_shift_oe;
    reg ctl_alu_op2_oe;
    reg ctl_alu_res_oe;
    reg ctl_alu_op1_oe;
    reg ctl_alu_bs_oe;
    reg ctl_alu_op1_sel_bus;
    reg ctl_alu_op1_sel_low;
    reg ctl_alu_op1_sel_zero;
    reg ctl_alu_op2_sel_zero;
    reg ctl_alu_op2_sel_bus;
    reg ctl_alu_op2_sel_lq;
    reg ctl_alu_sel_op2_neg;
    reg ctl_alu_sel_op2_high;
    reg ctl_alu_core_R;
    reg ctl_alu_core_V;
    reg ctl_alu_core_S;
    
    wire alu_oe;
    wire alu_shift_oe;
    wire alu_op2_oe;
    wire alu_res_oe;
    wire alu_op1_oe;
    wire alu_bs_oe;
    wire alu_op1_sel_bus;
    wire alu_op1_sel_low;
    wire alu_op1_sel_zero;
    wire alu_op2_sel_zero;
    wire alu_op2_sel_bus;
    wire alu_op2_sel_lq;
    wire alu_sel_op2_neg;
    wire alu_sel_op2_high;
    wire alu_core_R;
    wire alu_core_V;
    wire alu_core_S;
    
    // DUT instantiation
    alu_select dut (
        .ctl_alu_oe(ctl_alu_oe),
        .ctl_alu_shift_oe(ctl_alu_shift_oe),
        .ctl_alu_op2_oe(ctl_alu_op2_oe),
        .ctl_alu_res_oe(ctl_alu_res_oe),
        .ctl_alu_op1_oe(ctl_alu_op1_oe),
        .ctl_alu_bs_oe(ctl_alu_bs_oe),
        .ctl_alu_op1_sel_bus(ctl_alu_op1_sel_bus),
        .ctl_alu_op1_sel_low(ctl_alu_op1_sel_low),
        .ctl_alu_op1_sel_zero(ctl_alu_op1_sel_zero),
        .ctl_alu_op2_sel_zero(ctl_alu_op2_sel_zero),
        .ctl_alu_op2_sel_bus(ctl_alu_op2_sel_bus),
        .ctl_alu_op2_sel_lq(ctl_alu_op2_sel_lq),
        .ctl_alu_sel_op2_neg(ctl_alu_sel_op2_neg),
        .ctl_alu_sel_op2_high(ctl_alu_sel_op2_high),
        .ctl_alu_core_R(ctl_alu_core_R),
        .ctl_alu_core_V(ctl_alu_core_V),
        .ctl_alu_core_S(ctl_alu_core_S),
        .alu_oe(alu_oe),
        .alu_shift_oe(alu_shift_oe),
        .alu_op2_oe(alu_op2_oe),
        .alu_res_oe(alu_res_oe),
        .alu_op1_oe(alu_op1_oe),
        .alu_bs_oe(alu_bs_oe),
        .alu_op1_sel_bus(alu_op1_sel_bus),
        .alu_op1_sel_low(alu_op1_sel_low),
        .alu_op1_sel_zero(alu_op1_sel_zero),
        .alu_op2_sel_zero(alu_op2_sel_zero),
        .alu_op2_sel_bus(alu_op2_sel_bus),
        .alu_op2_sel_lq(alu_op2_sel_lq),
        .alu_sel_op2_neg(alu_sel_op2_neg),
        .alu_sel_op2_high(alu_sel_op2_high),
        .alu_core_R(alu_core_R),
        .alu_core_V(alu_core_V),
        .alu_core_S(alu_core_S)
    );
    
    // Task to check output enables
    task check_output_enables;
        input [5:0] expected;
        input [127:0] test_name;
        begin
            #1; // Allow combinational logic to settle
            if (alu_oe !== expected[0])
                $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_oe mismatch (expected %b, got %b)", test_name, expected[0], alu_oe);
            if (alu_shift_oe !== expected[1])
                $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_shift_oe mismatch (expected %b, got %b)", test_name, expected[1], alu_shift_oe);
            if (alu_op2_oe !== expected[2])
                $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_op2_oe mismatch (expected %b, got %b)", test_name, expected[2], alu_op2_oe);
            if (alu_res_oe !== expected[3])
                $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_res_oe mismatch (expected %b, got %b)", test_name, expected[3], alu_res_oe);
            if (alu_op1_oe !== expected[4])
                $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_op1_oe mismatch (expected %b, got %b)", test_name, expected[4], alu_op1_oe);
            if (alu_bs_oe !== expected[5])
                $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_bs_oe mismatch (expected %b, got %b)", test_name, expected[5], alu_bs_oe);
        end
    endtask
    
    // Task to set all control signals
    task set_controls;
        input [5:0] oe_values;
        input [10:0] other_values;
        begin
            ctl_alu_oe = oe_values[0];
            ctl_alu_shift_oe = oe_values[1];
            ctl_alu_op2_oe = oe_values[2];
            ctl_alu_res_oe = oe_values[3];
            ctl_alu_op1_oe = oe_values[4];
            ctl_alu_bs_oe = oe_values[5];
            
            ctl_alu_op1_sel_bus = other_values[0];
            ctl_alu_op1_sel_low = other_values[1];
            ctl_alu_op1_sel_zero = other_values[2];
            ctl_alu_op2_sel_zero = other_values[3];
            ctl_alu_op2_sel_bus = other_values[4];
            ctl_alu_op2_sel_lq = other_values[5];
            ctl_alu_sel_op2_neg = other_values[6];
            ctl_alu_sel_op2_high = other_values[7];
            ctl_alu_core_R = other_values[8];
            ctl_alu_core_V = other_values[9];
            ctl_alu_core_S = other_values[10];
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize all signals
        set_controls(6'b000000, 11'b00000000000);
        #1;
        
        // Test alu_oe_0
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "alu_oe_0");
        
        // Test alu_oe_1
        set_controls(6'b000001, 11'b00000000000);
        check_output_enables(6'b000001, "alu_oe_1");
        
        // Test alu_shift_oe_0
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "alu_shift_oe_0");
        
        // Test alu_shift_oe_1
        set_controls(6'b000010, 11'b00000000000);
        check_output_enables(6'b000010, "alu_shift_oe_1");
        
        // Test alu_op2_oe_0
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "alu_op2_oe_0");
        
        // Test alu_op2_oe_1
        set_controls(6'b000100, 11'b00000000000);
        check_output_enables(6'b000100, "alu_op2_oe_1");
        
        // Test alu_res_oe_0
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "alu_res_oe_0");
        
        // Test alu_res_oe_1
        set_controls(6'b001000, 11'b00000000000);
        check_output_enables(6'b001000, "alu_res_oe_1");
        
        // Test alu_op1_oe_0
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "alu_op1_oe_0");
        
        // Test alu_op1_oe_1
        set_controls(6'b010000, 11'b00000000000);
        check_output_enables(6'b010000, "alu_op1_oe_1");
        
        // Test alu_bs_oe_0
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "alu_bs_oe_0");
        
        // Test alu_bs_oe_1
        set_controls(6'b100000, 11'b00000000000);
        check_output_enables(6'b100000, "alu_bs_oe_1");
        
        // Test all_low
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "all_low");
        
        // Test all_high
        set_controls(6'b111111, 11'b11111111111);
        check_output_enables(6'b111111, "all_high");
        
        // Test alternating_0 (even bits high: oe, op2_oe, op1_oe)
        set_controls(6'b010101, 11'b01010101010);
        check_output_enables(6'b010101, "alternating_0");
        
        // Test alternating_1 (odd bits high: shift_oe, res_oe, bs_oe)
        set_controls(6'b101010, 11'b10101010101);
        check_output_enables(6'b101010, "alternating_1");
        
        // Additional check: verify other outputs are also correctly forwarded
        // Test with all other signals high
        set_controls(6'b111111, 11'b11111111111);
        #1;
        if (alu_op1_sel_bus !== 1'b1)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op1_sel_bus forwarding failed");
        if (alu_op1_sel_low !== 1'b1)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op1_sel_low forwarding failed");
        if (alu_op1_sel_zero !== 1'b1)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op1_sel_zero forwarding failed");
        if (alu_op2_sel_zero !== 1'b1)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op2_sel_zero forwarding failed");
        if (alu_op2_sel_bus !== 1'b1)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op2_sel_bus forwarding failed");
        if (alu_op2_sel_lq !== 1'b1)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op2_sel_lq forwarding failed");
        if (alu_sel_op2_neg !== 1'b1)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] sel_op2_neg forwarding failed");
        if (alu_sel_op2_high !== 1'b1)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] sel_op2_high forwarding failed");
        if (alu_core_R !== 1'b1)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] core_R forwarding failed");
        if (alu_core_V !== 1'b1)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] core_V forwarding failed");
        if (alu_core_S !== 1'b1)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] core_S forwarding failed");
        
        // Test with all other signals low
        set_controls(6'b000000, 11'b00000000000);
        #1;
        if (alu_op1_sel_bus !== 1'b0)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op1_sel_bus forwarding failed (low)");
        if (alu_op1_sel_low !== 1'b0)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op1_sel_low forwarding failed (low)");
        if (alu_op1_sel_zero !== 1'b0)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op1_sel_zero forwarding failed (low)");
        if (alu_op2_sel_zero !== 1'b0)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op2_sel_zero forwarding failed (low)");
        if (alu_op2_sel_bus !== 1'b0)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op2_sel_bus forwarding failed (low)");
        if (alu_op2_sel_lq !== 1'b0)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op2_sel_lq forwarding failed (low)");
        if (alu_sel_op2_neg !== 1'b0)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] sel_op2_neg forwarding failed (low)");
        if (alu_sel_op2_high !== 1'b0)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] sel_op2_high forwarding failed (low)");
        if (alu_core_R !== 1'b0)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] core_R forwarding failed (low)");
        if (alu_core_V !== 1'b0)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] core_V forwarding failed (low)");
        if (alu_core_S !== 1'b0)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] core_S forwarding failed (low)");
        
        $display("PASS: [REQ_OUTPUT_ENABLES]");
        $finish;
    end

endmodule
