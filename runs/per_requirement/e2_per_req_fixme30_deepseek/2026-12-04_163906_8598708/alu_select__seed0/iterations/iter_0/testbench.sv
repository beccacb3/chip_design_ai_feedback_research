`timescale 1ns/1ps

// ===== Requirement Group: REQ_OUTPUT_ENABLES =====
module tb_REQ_OUTPUT_ENABLES;
    reg __req_done = 1'b0;
    // DUT interface signals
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
    
    // Task to check all output enables
    task check_output_enables;
        input [5:0] expected;
        input [127:0] test_name;
        begin
            #1; // Small delay for combinational logic to settle
            if (alu_oe !== expected[0])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_oe mismatch. Expected %b, got %b", test_name, expected[0], alu_oe); end
            if (alu_shift_oe !== expected[1])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_shift_oe mismatch. Expected %b, got %b", test_name, expected[1], alu_shift_oe); end
            if (alu_op2_oe !== expected[2])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_op2_oe mismatch. Expected %b, got %b", test_name, expected[2], alu_op2_oe); end
            if (alu_res_oe !== expected[3])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_res_oe mismatch. Expected %b, got %b", test_name, expected[3], alu_res_oe); end
            if (alu_op1_oe !== expected[4])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_op1_oe mismatch. Expected %b, got %b", test_name, expected[4], alu_op1_oe); end
            if (alu_bs_oe !== expected[5])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_bs_oe mismatch. Expected %b, got %b", test_name, expected[5], alu_bs_oe); end
        end
    endtask
    
    // Task to set all output enable inputs
    task set_output_enables;
        input [5:0] values;
        begin
            ctl_alu_oe = values[0];
            ctl_alu_shift_oe = values[1];
            ctl_alu_op2_oe = values[2];
            ctl_alu_res_oe = values[3];
            ctl_alu_op1_oe = values[4];
            ctl_alu_bs_oe = values[5];
        end
    endtask
    
    // Task to set all other control signals to a fixed value
    task set_other_signals;
        input value;
        begin
            ctl_alu_op1_sel_bus = value;
            ctl_alu_op1_sel_low = value;
            ctl_alu_op1_sel_zero = value;
            ctl_alu_op2_sel_zero = value;
            ctl_alu_op2_sel_bus = value;
            ctl_alu_op2_sel_lq = value;
            ctl_alu_sel_op2_neg = value;
            ctl_alu_sel_op2_high = value;
            ctl_alu_core_R = value;
            ctl_alu_core_V = value;
            ctl_alu_core_S = value;
        end
    endtask
    
    // Task to check all other signals are correctly forwarded
    task check_other_signals;
        input [10:0] expected;
        input [127:0] test_name;
        begin
            #1;
            if (alu_op1_sel_bus !== expected[0])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_op1_sel_bus mismatch. Expected %b, got %b", test_name, expected[0], alu_op1_sel_bus); end
            if (alu_op1_sel_low !== expected[1])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_op1_sel_low mismatch. Expected %b, got %b", test_name, expected[1], alu_op1_sel_low); end
            if (alu_op1_sel_zero !== expected[2])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_op1_sel_zero mismatch. Expected %b, got %b", test_name, expected[2], alu_op1_sel_zero); end
            if (alu_op2_sel_zero !== expected[3])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_op2_sel_zero mismatch. Expected %b, got %b", test_name, expected[3], alu_op2_sel_zero); end
            if (alu_op2_sel_bus !== expected[4])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_op2_sel_bus mismatch. Expected %b, got %b", test_name, expected[4], alu_op2_sel_bus); end
            if (alu_op2_sel_lq !== expected[5])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_op2_sel_lq mismatch. Expected %b, got %b", test_name, expected[5], alu_op2_sel_lq); end
            if (alu_sel_op2_neg !== expected[6])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_sel_op2_neg mismatch. Expected %b, got %b", test_name, expected[6], alu_sel_op2_neg); end
            if (alu_sel_op2_high !== expected[7])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_sel_op2_high mismatch. Expected %b, got %b", test_name, expected[7], alu_sel_op2_high); end
            if (alu_core_R !== expected[8])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_core_R mismatch. Expected %b, got %b", test_name, expected[8], alu_core_R); end
            if (alu_core_V !== expected[9])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_core_V mismatch. Expected %b, got %b", test_name, expected[9], alu_core_V); end
            if (alu_core_S !== expected[10])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_core_S mismatch. Expected %b, got %b", test_name, expected[10], alu_core_S); end
        end
    endtask
    
    initial begin
        // Initialize all signals
        ctl_alu_oe = 0;
        ctl_alu_shift_oe = 0;
        ctl_alu_op2_oe = 0;
        ctl_alu_res_oe = 0;
        ctl_alu_op1_oe = 0;
        ctl_alu_bs_oe = 0;
        set_other_signals(0);
        
        // Test individual enable signals
        // alu_oe_0
        set_output_enables(6'b000000);
        set_other_signals(0);
        check_output_enables(6'b000000, "alu_oe_0");
        check_other_signals(11'b00000000000, "alu_oe_0");
        
        // alu_oe_1
        set_output_enables(6'b000001);
        set_other_signals(0);
        check_output_enables(6'b000001, "alu_oe_1");
        check_other_signals(11'b00000000000, "alu_oe_1");
        
        // alu_shift_oe_0
        set_output_enables(6'b000000);
        set_other_signals(0);
        check_output_enables(6'b000000, "alu_shift_oe_0");
        check_other_signals(11'b00000000000, "alu_shift_oe_0");
        
        // alu_shift_oe_1
        set_output_enables(6'b000010);
        set_other_signals(0);
        check_output_enables(6'b000010, "alu_shift_oe_1");
        check_other_signals(11'b00000000000, "alu_shift_oe_1");
        
        // alu_op2_oe_0
        set_output_enables(6'b000000);
        set_other_signals(0);
        check_output_enables(6'b000000, "alu_op2_oe_0");
        check_other_signals(11'b00000000000, "alu_op2_oe_0");
        
        // alu_op2_oe_1
        set_output_enables(6'b000100);
        set_other_signals(0);
        check_output_enables(6'b000100, "alu_op2_oe_1");
        check_other_signals(11'b00000000000, "alu_op2_oe_1");
        
        // alu_res_oe_0
        set_output_enables(6'b000000);
        set_other_signals(0);
        check_output_enables(6'b000000, "alu_res_oe_0");
        check_other_signals(11'b00000000000, "alu_res_oe_0");
        
        // alu_res_oe_1
        set_output_enables(6'b001000);
        set_other_signals(0);
        check_output_enables(6'b001000, "alu_res_oe_1");
        check_other_signals(11'b00000000000, "alu_res_oe_1");
        
        // alu_op1_oe_0
        set_output_enables(6'b000000);
        set_other_signals(0);
        check_output_enables(6'b000000, "alu_op1_oe_0");
        check_other_signals(11'b00000000000, "alu_op1_oe_0");
        
        // alu_op1_oe_1
        set_output_enables(6'b010000);
        set_other_signals(0);
        check_output_enables(6'b010000, "alu_op1_oe_1");
        check_other_signals(11'b00000000000, "alu_op1_oe_1");
        
        // alu_bs_oe_0
        set_output_enables(6'b000000);
        set_other_signals(0);
        check_output_enables(6'b000000, "alu_bs_oe_0");
        check_other_signals(11'b00000000000, "alu_bs_oe_0");
        
        // alu_bs_oe_1
        set_output_enables(6'b100000);
        set_other_signals(0);
        check_output_enables(6'b100000, "alu_bs_oe_1");
        check_other_signals(11'b00000000000, "alu_bs_oe_1");
        
        // all_low
        set_output_enables(6'b000000);
        set_other_signals(0);
        check_output_enables(6'b000000, "all_low");
        check_other_signals(11'b00000000000, "all_low");
        
        // all_high
        set_output_enables(6'b111111);
        set_other_signals(1);
        check_output_enables(6'b111111, "all_high");
        check_other_signals(11'b11111111111, "all_high");
        
        // alternating_0 (even bits high: oe, op2_oe, op1_oe)
        set_output_enables(6'b010101);
        set_other_signals(0);
        check_output_enables(6'b010101, "alternating_0");
        check_other_signals(11'b00000000000, "alternating_0");
        
        // alternating_1 (odd bits high: shift_oe, res_oe, bs_oe)
        set_output_enables(6'b101010);
        set_other_signals(0);
        check_output_enables(6'b101010, "alternating_1");
        check_other_signals(11'b00000000000, "alternating_1");
        
        $display("PASS: [REQ_OUTPUT_ENABLES]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_CORE_FLAGS =====
module tb_REQ_CORE_FLAGS;
    reg __req_done = 1'b0;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_core_R expected %0b, got %0b", 
                   test_name, expected_r, alu_core_R); end
        if (alu_core_V !== expected_v)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_core_V expected %0b, got %0b", 
                   test_name, expected_v, alu_core_V); end
        if (alu_core_S !== expected_s)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_core_S expected %0b, got %0b", 
                   test_name, expected_s, alu_core_S); end
    end
    endtask
    
    // Task to check all outputs match inputs (for completeness)
    task check_all_outputs(
        input [127:0] test_name
    );
    begin
        if (alu_oe !== ctl_alu_oe)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_oe mismatch", test_name); end
        if (alu_shift_oe !== ctl_alu_shift_oe)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_shift_oe mismatch", test_name); end
        if (alu_op2_oe !== ctl_alu_op2_oe)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op2_oe mismatch", test_name); end
        if (alu_res_oe !== ctl_alu_res_oe)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_res_oe mismatch", test_name); end
        if (alu_op1_oe !== ctl_alu_op1_oe)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op1_oe mismatch", test_name); end
        if (alu_bs_oe !== ctl_alu_bs_oe)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_bs_oe mismatch", test_name); end
        if (alu_op1_sel_bus !== ctl_alu_op1_sel_bus)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op1_sel_bus mismatch", test_name); end
        if (alu_op1_sel_low !== ctl_alu_op1_sel_low)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op1_sel_low mismatch", test_name); end
        if (alu_op1_sel_zero !== ctl_alu_op1_sel_zero)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op1_sel_zero mismatch", test_name); end
        if (alu_op2_sel_zero !== ctl_alu_op2_sel_zero)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op2_sel_zero mismatch", test_name); end
        if (alu_op2_sel_bus !== ctl_alu_op2_sel_bus)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op2_sel_bus mismatch", test_name); end
        if (alu_op2_sel_lq !== ctl_alu_op2_sel_lq)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_op2_sel_lq mismatch", test_name); end
        if (alu_sel_op2_neg !== ctl_alu_sel_op2_neg)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_sel_op2_neg mismatch", test_name); end
        if (alu_sel_op2_high !== ctl_alu_sel_op2_high)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %0s: alu_sel_op2_high mismatch", test_name); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module alu_select_combined_tb;
    tb_REQ_OUTPUT_ENABLES u_REQ_OUTPUT_ENABLES();
    tb_REQ_CORE_FLAGS u_REQ_CORE_FLAGS();

    initial begin
        wait (u_REQ_OUTPUT_ENABLES.__req_done && u_REQ_CORE_FLAGS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
