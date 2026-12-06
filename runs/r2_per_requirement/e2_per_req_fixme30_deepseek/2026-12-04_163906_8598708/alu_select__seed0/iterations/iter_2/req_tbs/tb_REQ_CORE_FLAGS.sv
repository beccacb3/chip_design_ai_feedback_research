`timescale 1ns/1ps

module tb_REQ_CORE_FLAGS;
    // DUT interface signals
    reg ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe;
    reg ctl_alu_op1_oe, ctl_alu_bs_oe;
    reg ctl_alu_op1_sel_bus, ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero;
    reg ctl_alu_op2_sel_zero, ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq;
    reg ctl_alu_sel_op2_neg, ctl_alu_sel_op2_high;
    reg ctl_alu_core_R, ctl_alu_core_V, ctl_alu_core_S;
    
    wire alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, alu_op1_oe, alu_bs_oe;
    wire alu_op1_sel_bus, alu_op1_sel_low, alu_op1_sel_zero;
    wire alu_op2_sel_zero, alu_op2_sel_bus, alu_op2_sel_lq;
    wire alu_sel_op2_neg, alu_sel_op2_high;
    wire alu_core_R, alu_core_V, alu_core_S;
    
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
    
    // Task to set all control inputs
    task set_inputs(
        input r, v, s,
        input oe, shift_oe, op2_oe, res_oe, op1_oe, bs_oe,
        input op1_bus, op1_low, op1_zero,
        input op2_zero, op2_bus, op2_lq,
        input op2_neg, op2_high
    );
    begin
        ctl_alu_core_R = r;
        ctl_alu_core_V = v;
        ctl_alu_core_S = s;
        ctl_alu_oe = oe;
        ctl_alu_shift_oe = shift_oe;
        ctl_alu_op2_oe = op2_oe;
        ctl_alu_res_oe = res_oe;
        ctl_alu_op1_oe = op1_oe;
        ctl_alu_bs_oe = bs_oe;
        ctl_alu_op1_sel_bus = op1_bus;
        ctl_alu_op1_sel_low = op1_low;
        ctl_alu_op1_sel_zero = op1_zero;
        ctl_alu_op2_sel_zero = op2_zero;
        ctl_alu_op2_sel_bus = op2_bus;
        ctl_alu_op2_sel_lq = op2_lq;
        ctl_alu_sel_op2_neg = op2_neg;
        ctl_alu_sel_op2_high = op2_high;
        #1; // Allow combinational logic to settle
    end
    endtask
    
    // Task to check core flag outputs
    task check_core_flags(
        input expected_r, expected_v, expected_s,
        input [127:0] test_name
    );
    begin
        if (alu_core_R !== expected_r)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_core_R expected %0b, got %0b", 
                   test_name, expected_r, alu_core_R);
        if (alu_core_V !== expected_v)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_core_V expected %0b, got %0b", 
                   test_name, expected_v, alu_core_V);
        if (alu_core_S !== expected_s)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_core_S expected %0b, got %0b", 
                   test_name, expected_s, alu_core_S);
    end
    endtask
    
    // Task to check all outputs match inputs (for completeness)
    task check_all_outputs(
        input [127:0] test_name
    );
    begin
        if (alu_oe !== ctl_alu_oe)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_oe mismatch", test_name);
        if (alu_shift_oe !== ctl_alu_shift_oe)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_shift_oe mismatch", test_name);
        if (alu_op2_oe !== ctl_alu_op2_oe)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op2_oe mismatch", test_name);
        if (alu_res_oe !== ctl_alu_res_oe)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_res_oe mismatch", test_name);
        if (alu_op1_oe !== ctl_alu_op1_oe)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op1_oe mismatch", test_name);
        if (alu_bs_oe !== ctl_alu_bs_oe)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_bs_oe mismatch", test_name);
        if (alu_op1_sel_bus !== ctl_alu_op1_sel_bus)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op1_sel_bus mismatch", test_name);
        if (alu_op1_sel_low !== ctl_alu_op1_sel_low)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op1_sel_low mismatch", test_name);
        if (alu_op1_sel_zero !== ctl_alu_op1_sel_zero)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op1_sel_zero mismatch", test_name);
        if (alu_op2_sel_zero !== ctl_alu_op2_sel_zero)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op2_sel_zero mismatch", test_name);
        if (alu_op2_sel_bus !== ctl_alu_op2_sel_bus)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op2_sel_bus mismatch", test_name);
        if (alu_op2_sel_lq !== ctl_alu_op2_sel_lq)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op2_sel_lq mismatch", test_name);
        if (alu_sel_op2_neg !== ctl_alu_sel_op2_neg)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_sel_op2_neg mismatch", test_name);
        if (alu_sel_op2_high !== ctl_alu_sel_op2_high)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_sel_op2_high mismatch", test_name);
    end
    endtask
    
    initial begin
        // Initialize all inputs to 0
        set_inputs(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        
        // Test: alu_core_r_0
        set_inputs(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        check_core_flags(0, 0, 0, "alu_core_r_0");
        check_all_outputs("alu_core_r_0");
        
        // Test: alu_core_r_1
        set_inputs(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        check_core_flags(1, 0, 0, "alu_core_r_1");
        check_all_outputs("alu_core_r_1");
        
        // Test: alu_core_v_0
        set_inputs(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        check_core_flags(0, 0, 0, "alu_core_v_0");
        check_all_outputs("alu_core_v_0");
        
        // Test: alu_core_v_1
        set_inputs(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        check_core_flags(0, 1, 0, "alu_core_v_1");
        check_all_outputs("alu_core_v_1");
        
        // Test: alu_core_s_0
        set_inputs(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        check_core_flags(0, 0, 0, "alu_core_s_0");
        check_all_outputs("alu_core_s_0");
        
        // Test: alu_core_s_1
        set_inputs(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        check_core_flags(0, 0, 1, "alu_core_s_1");
        check_all_outputs("alu_core_s_1");
        
        // Test: all_low (all inputs 0)
        set_inputs(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        check_core_flags(0, 0, 0, "all_low");
        check_all_outputs("all_low");
        
        // Test: all_high (all inputs 1)
        set_inputs(1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1);
        check_core_flags(1, 1, 1, "all_high");
        check_all_outputs("all_high");
        
        // Test: alternating_0 (pattern 1010...)
        set_inputs(1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1);
        check_core_flags(1, 0, 1, "alternating_0");
        check_all_outputs("alternating_0");
        
        // Test: alternating_1 (pattern 0101...)
        set_inputs(0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0);
        check_core_flags(0, 1, 0, "alternating_1");
        check_all_outputs("alternating_1");
        
        $display("PASS: [REQ_CORE_FLAGS]");
        $finish;
    end

endmodule
