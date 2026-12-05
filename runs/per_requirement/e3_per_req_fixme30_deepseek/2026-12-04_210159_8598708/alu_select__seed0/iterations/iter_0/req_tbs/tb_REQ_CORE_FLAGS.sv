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
    
    // Task to check core flags
    task check_core_flags;
        input [2:0] expected;
        begin
            #1; // Allow combinational logic to settle
            if (alu_core_R !== expected[0])
                $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_R mismatch: expected %b, got %b", expected[0], alu_core_R);
            if (alu_core_V !== expected[1])
                $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_V mismatch: expected %b, got %b", expected[1], alu_core_V);
            if (alu_core_S !== expected[2])
                $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_S mismatch: expected %b, got %b", expected[2], alu_core_S);
        end
    endtask
    
    // Task to set core flags
    task set_core_flags;
        input r, v, s;
        begin
            ctl_alu_core_R = r;
            ctl_alu_core_V = v;
            ctl_alu_core_S = s;
        end
    endtask
    
    // Task to set all other inputs to a fixed value
    task set_other_inputs;
        input val;
        begin
            ctl_alu_oe = val;
            ctl_alu_shift_oe = val;
            ctl_alu_op2_oe = val;
            ctl_alu_res_oe = val;
            ctl_alu_op1_oe = val;
            ctl_alu_bs_oe = val;
            ctl_alu_op1_sel_bus = val;
            ctl_alu_op1_sel_low = val;
            ctl_alu_op1_sel_zero = val;
            ctl_alu_op2_sel_zero = val;
            ctl_alu_op2_sel_bus = val;
            ctl_alu_op2_sel_lq = val;
            ctl_alu_sel_op2_neg = val;
            ctl_alu_sel_op2_high = val;
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize all inputs
        set_other_inputs(0);
        set_core_flags(0, 0, 0);
        #1;
        
        // Test alu_core_r_0
        set_core_flags(0, 0, 0);
        check_core_flags(3'b000);
        
        // Test alu_core_r_1
        set_core_flags(1, 0, 0);
        check_core_flags(3'b001);
        
        // Test alu_core_v_0
        set_core_flags(0, 0, 0);
        check_core_flags(3'b000);
        
        // Test alu_core_v_1
        set_core_flags(0, 1, 0);
        check_core_flags(3'b010);
        
        // Test alu_core_s_0
        set_core_flags(0, 0, 0);
        check_core_flags(3'b000);
        
        // Test alu_core_s_1
        set_core_flags(0, 0, 1);
        check_core_flags(3'b100);
        
        // Test all_low
        set_other_inputs(0);
        set_core_flags(0, 0, 0);
        check_core_flags(3'b000);
        
        // Test all_high
        set_other_inputs(1);
        set_core_flags(1, 1, 1);
        check_core_flags(3'b111);
        
        // Test alternating_0 (R=0, V=1, S=0)
        set_other_inputs(0);
        set_core_flags(0, 1, 0);
        check_core_flags(3'b010);
        
        // Test alternating_1 (R=1, V=0, S=1)
        set_other_inputs(1);
        set_core_flags(1, 0, 1);
        check_core_flags(3'b101);
        
        // Additional check: verify all other outputs are also correctly forwarded
        // This ensures the core flags are not interfering with other signals
        set_other_inputs(1);
        set_core_flags(1, 1, 1);
        #1;
        if (alu_oe !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_oe not forwarded correctly");
        if (alu_shift_oe !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_shift_oe not forwarded correctly");
        if (alu_op2_oe !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_oe not forwarded correctly");
        if (alu_res_oe !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_res_oe not forwarded correctly");
        if (alu_op1_oe !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_oe not forwarded correctly");
        if (alu_bs_oe !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_bs_oe not forwarded correctly");
        if (alu_op1_sel_bus !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_sel_bus not forwarded correctly");
        if (alu_op1_sel_low !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_sel_low not forwarded correctly");
        if (alu_op1_sel_zero !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_sel_zero not forwarded correctly");
        if (alu_op2_sel_zero !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_sel_zero not forwarded correctly");
        if (alu_op2_sel_bus !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_sel_bus not forwarded correctly");
        if (alu_op2_sel_lq !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_sel_lq not forwarded correctly");
        if (alu_sel_op2_neg !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_sel_op2_neg not forwarded correctly");
        if (alu_sel_op2_high !== 1'b1)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_sel_op2_high not forwarded correctly");
        
        // Test with all zeros to verify other outputs
        set_other_inputs(0);
        set_core_flags(0, 0, 0);
        #1;
        if (alu_oe !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_oe not forwarded correctly (zero case)");
        if (alu_shift_oe !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_shift_oe not forwarded correctly (zero case)");
        if (alu_op2_oe !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_oe not forwarded correctly (zero case)");
        if (alu_res_oe !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_res_oe not forwarded correctly (zero case)");
        if (alu_op1_oe !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_oe not forwarded correctly (zero case)");
        if (alu_bs_oe !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_bs_oe not forwarded correctly (zero case)");
        if (alu_op1_sel_bus !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_sel_bus not forwarded correctly (zero case)");
        if (alu_op1_sel_low !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_sel_low not forwarded correctly (zero case)");
        if (alu_op1_sel_zero !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_sel_zero not forwarded correctly (zero case)");
        if (alu_op2_sel_zero !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_sel_zero not forwarded correctly (zero case)");
        if (alu_op2_sel_bus !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_sel_bus not forwarded correctly (zero case)");
        if (alu_op2_sel_lq !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_sel_lq not forwarded correctly (zero case)");
        if (alu_sel_op2_neg !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_sel_op2_neg not forwarded correctly (zero case)");
        if (alu_sel_op2_high !== 1'b0)
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_sel_op2_high not forwarded correctly (zero case)");
        
        $display("PASS: [REQ_CORE_FLAGS]");
        $finish;
    end

endmodule
