`timescale 1ns/1ps

// ===== Requirement Group: REQ_OUTPUT_ENABLES =====
module tb_REQ_OUTPUT_ENABLES;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_oe mismatch (expected %b, got %b)", test_name, expected[0], alu_oe); end
            if (alu_shift_oe !== expected[1])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_shift_oe mismatch (expected %b, got %b)", test_name, expected[1], alu_shift_oe); end
            if (alu_op2_oe !== expected[2])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_op2_oe mismatch (expected %b, got %b)", test_name, expected[2], alu_op2_oe); end
            if (alu_res_oe !== expected[3])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_res_oe mismatch (expected %b, got %b)", test_name, expected[3], alu_res_oe); end
            if (alu_op1_oe !== expected[4])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_op1_oe mismatch (expected %b, got %b)", test_name, expected[4], alu_op1_oe); end
            if (alu_bs_oe !== expected[5])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s: alu_bs_oe mismatch (expected %b, got %b)", test_name, expected[5], alu_bs_oe); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op1_sel_bus forwarding failed"); end
        if (alu_op1_sel_low !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op1_sel_low forwarding failed"); end
        if (alu_op1_sel_zero !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op1_sel_zero forwarding failed"); end
        if (alu_op2_sel_zero !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op2_sel_zero forwarding failed"); end
        if (alu_op2_sel_bus !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op2_sel_bus forwarding failed"); end
        if (alu_op2_sel_lq !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op2_sel_lq forwarding failed"); end
        if (alu_sel_op2_neg !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] sel_op2_neg forwarding failed"); end
        if (alu_sel_op2_high !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] sel_op2_high forwarding failed"); end
        if (alu_core_R !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] core_R forwarding failed"); end
        if (alu_core_V !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] core_V forwarding failed"); end
        if (alu_core_S !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] core_S forwarding failed"); end
        
        // Test with all other signals low
        set_controls(6'b000000, 11'b00000000000);
        #1;
        if (alu_op1_sel_bus !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op1_sel_bus forwarding failed (low)"); end
        if (alu_op1_sel_low !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op1_sel_low forwarding failed (low)"); end
        if (alu_op1_sel_zero !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op1_sel_zero forwarding failed (low)"); end
        if (alu_op2_sel_zero !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op2_sel_zero forwarding failed (low)"); end
        if (alu_op2_sel_bus !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op2_sel_bus forwarding failed (low)"); end
        if (alu_op2_sel_lq !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] op2_sel_lq forwarding failed (low)"); end
        if (alu_sel_op2_neg !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] sel_op2_neg forwarding failed (low)"); end
        if (alu_sel_op2_high !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] sel_op2_high forwarding failed (low)"); end
        if (alu_core_R !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] core_R forwarding failed (low)"); end
        if (alu_core_V !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] core_V forwarding failed (low)"); end
        if (alu_core_S !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] core_S forwarding failed (low)"); end
        
        $display("PASS: [REQ_OUTPUT_ENABLES]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_SELECTS =====
module tb_REQ_OPERAND_SELECTS;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe;
    logic ctl_alu_op1_oe, ctl_alu_bs_oe;
    logic ctl_alu_op1_sel_bus, ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero;
    logic ctl_alu_op2_sel_zero, ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq;
    logic ctl_alu_sel_op2_neg, ctl_alu_sel_op2_high;
    logic ctl_alu_core_R, ctl_alu_core_V, ctl_alu_core_S;
    
    logic alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe;
    logic alu_op1_oe, alu_bs_oe;
    logic alu_op1_sel_bus, alu_op1_sel_low, alu_op1_sel_zero;
    logic alu_op2_sel_zero, alu_op2_sel_bus, alu_op2_sel_lq;
    logic alu_sel_op2_neg, alu_sel_op2_high;
    logic alu_core_R, alu_core_V, alu_core_S;
    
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
    
    // Task to apply stimulus and check outputs
    task automatic check_operand_selects(
        input logic op1_bus, op1_low, op1_zero,
        input logic op2_zero, op2_bus, op2_lq,
        input logic op2_neg, op2_high,
        input string scenario_name
    );
        // Set all operand select inputs
        ctl_alu_op1_sel_bus = op1_bus;
        ctl_alu_op1_sel_low = op1_low;
        ctl_alu_op1_sel_zero = op1_zero;
        ctl_alu_op2_sel_zero = op2_zero;
        ctl_alu_op2_sel_bus = op2_bus;
        ctl_alu_op2_sel_lq = op2_lq;
        ctl_alu_sel_op2_neg = op2_neg;
        ctl_alu_sel_op2_high = op2_high;
        
        // Set other inputs to known values
        ctl_alu_oe = 0;
        ctl_alu_shift_oe = 0;
        ctl_alu_op2_oe = 0;
        ctl_alu_res_oe = 0;
        ctl_alu_op1_oe = 0;
        ctl_alu_bs_oe = 0;
        ctl_alu_core_R = 0;
        ctl_alu_core_V = 0;
        ctl_alu_core_S = 0;
        
        #1; // Allow combinational logic to settle
        
        // Check operand 1 selects
        if (alu_op1_sel_bus !== op1_bus)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_sel_bus mismatch (expected %0b, got %0b)", scenario_name, op1_bus, alu_op1_sel_bus); end
        if (alu_op1_sel_low !== op1_low)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_sel_low mismatch (expected %0b, got %0b)", scenario_name, op1_low, alu_op1_sel_low); end
        if (alu_op1_sel_zero !== op1_zero)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_sel_zero mismatch (expected %0b, got %0b)", scenario_name, op1_zero, alu_op1_sel_zero); end
        
        // Check operand 2 selects
        if (alu_op2_sel_zero !== op2_zero)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_sel_zero mismatch (expected %0b, got %0b)", scenario_name, op2_zero, alu_op2_sel_zero); end
        if (alu_op2_sel_bus !== op2_bus)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_sel_bus mismatch (expected %0b, got %0b)", scenario_name, op2_bus, alu_op2_sel_bus); end
        if (alu_op2_sel_lq !== op2_lq)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_sel_lq mismatch (expected %0b, got %0b)", scenario_name, op2_lq, alu_op2_sel_lq); end
        
        // Check operand 2 modifiers
        if (alu_sel_op2_neg !== op2_neg)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_sel_op2_neg mismatch (expected %0b, got %0b)", scenario_name, op2_neg, alu_sel_op2_neg); end
        if (alu_sel_op2_high !== op2_high)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_sel_op2_high mismatch (expected %0b, got %0b)", scenario_name, op2_high, alu_sel_op2_high); end
    endtask
    
    // Task to check all other outputs remain unchanged (0 in our test)
    task automatic check_other_outputs_zero(input string scenario_name);
        if (alu_oe !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_oe mismatch (expected 0, got %0b)", scenario_name, alu_oe); end
        if (alu_shift_oe !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_shift_oe mismatch (expected 0, got %0b)", scenario_name, alu_shift_oe); end
        if (alu_op2_oe !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_oe mismatch (expected 0, got %0b)", scenario_name, alu_op2_oe); end
        if (alu_res_oe !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_res_oe mismatch (expected 0, got %0b)", scenario_name, alu_res_oe); end
        if (alu_op1_oe !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_oe mismatch (expected 0, got %0b)", scenario_name, alu_op1_oe); end
        if (alu_bs_oe !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_bs_oe mismatch (expected 0, got %0b)", scenario_name, alu_bs_oe); end
        if (alu_core_R !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_core_R mismatch (expected 0, got %0b)", scenario_name, alu_core_R); end
        if (alu_core_V !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_core_V mismatch (expected 0, got %0b)", scenario_name, alu_core_V); end
        if (alu_core_S !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_core_S mismatch (expected 0, got %0b)", scenario_name, alu_core_S); end
    endtask
    
    initial begin
        // Test individual signal scenarios
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_op1_sel_bus_0");
        check_other_outputs_zero("alu_op1_sel_bus_0");
        
        check_operand_selects(1, 0, 0, 0, 0, 0, 0, 0, "alu_op1_sel_bus_1");
        check_other_outputs_zero("alu_op1_sel_bus_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_op1_sel_low_0");
        check_other_outputs_zero("alu_op1_sel_low_0");
        
        check_operand_selects(0, 1, 0, 0, 0, 0, 0, 0, "alu_op1_sel_low_1");
        check_other_outputs_zero("alu_op1_sel_low_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_op1_sel_zero_0");
        check_other_outputs_zero("alu_op1_sel_zero_0");
        
        check_operand_selects(0, 0, 1, 0, 0, 0, 0, 0, "alu_op1_sel_zero_1");
        check_other_outputs_zero("alu_op1_sel_zero_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_op2_sel_zero_0");
        check_other_outputs_zero("alu_op2_sel_zero_0");
        
        check_operand_selects(0, 0, 0, 1, 0, 0, 0, 0, "alu_op2_sel_zero_1");
        check_other_outputs_zero("alu_op2_sel_zero_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_op2_sel_bus_0");
        check_other_outputs_zero("alu_op2_sel_bus_0");
        
        check_operand_selects(0, 0, 0, 0, 1, 0, 0, 0, "alu_op2_sel_bus_1");
        check_other_outputs_zero("alu_op2_sel_bus_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_op2_sel_lq_0");
        check_other_outputs_zero("alu_op2_sel_lq_0");
        
        check_operand_selects(0, 0, 0, 0, 0, 1, 0, 0, "alu_op2_sel_lq_1");
        check_other_outputs_zero("alu_op2_sel_lq_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_sel_op2_neg_0");
        check_other_outputs_zero("alu_sel_op2_neg_0");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 1, 0, "alu_sel_op2_neg_1");
        check_other_outputs_zero("alu_sel_op2_neg_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_sel_op2_high_0");
        check_other_outputs_zero("alu_sel_op2_high_0");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 1, "alu_sel_op2_high_1");
        check_other_outputs_zero("alu_sel_op2_high_1");
        
        // Test all low (all zeros)
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "all_low");
        check_other_outputs_zero("all_low");
        
        // Test all high (all ones)
        check_operand_selects(1, 1, 1, 1, 1, 1, 1, 1, "all_high");
        check_other_outputs_zero("all_high");
        
        // Test alternating patterns
        check_operand_selects(1, 0, 1, 0, 1, 0, 1, 0, "alternating_0");
        check_other_outputs_zero("alternating_0");
        
        check_operand_selects(0, 1, 0, 1, 0, 1, 0, 1, "alternating_1");
        check_other_outputs_zero("alternating_1");
        
        $display("PASS: [REQ_OPERAND_SELECTS]");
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
    
    // Task to check core flags
    task check_core_flags;
        input [2:0] expected;
        begin
            #1; // Allow combinational logic to settle
            if (alu_core_R !== expected[0])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_R mismatch: expected %b, got %b", expected[0], alu_core_R); end
            if (alu_core_V !== expected[1])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_V mismatch: expected %b, got %b", expected[1], alu_core_V); end
            if (alu_core_S !== expected[2])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_S mismatch: expected %b, got %b", expected[2], alu_core_S); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_oe not forwarded correctly"); end
        if (alu_shift_oe !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_shift_oe not forwarded correctly"); end
        if (alu_op2_oe !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_oe not forwarded correctly"); end
        if (alu_res_oe !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_res_oe not forwarded correctly"); end
        if (alu_op1_oe !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_oe not forwarded correctly"); end
        if (alu_bs_oe !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_bs_oe not forwarded correctly"); end
        if (alu_op1_sel_bus !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_sel_bus not forwarded correctly"); end
        if (alu_op1_sel_low !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_sel_low not forwarded correctly"); end
        if (alu_op1_sel_zero !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_sel_zero not forwarded correctly"); end
        if (alu_op2_sel_zero !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_sel_zero not forwarded correctly"); end
        if (alu_op2_sel_bus !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_sel_bus not forwarded correctly"); end
        if (alu_op2_sel_lq !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_sel_lq not forwarded correctly"); end
        if (alu_sel_op2_neg !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_sel_op2_neg not forwarded correctly"); end
        if (alu_sel_op2_high !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_sel_op2_high not forwarded correctly"); end
        
        // Test with all zeros to verify other outputs
        set_other_inputs(0);
        set_core_flags(0, 0, 0);
        #1;
        if (alu_oe !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_oe not forwarded correctly (zero case)"); end
        if (alu_shift_oe !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_shift_oe not forwarded correctly (zero case)"); end
        if (alu_op2_oe !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_oe not forwarded correctly (zero case)"); end
        if (alu_res_oe !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_res_oe not forwarded correctly (zero case)"); end
        if (alu_op1_oe !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_oe not forwarded correctly (zero case)"); end
        if (alu_bs_oe !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_bs_oe not forwarded correctly (zero case)"); end
        if (alu_op1_sel_bus !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_sel_bus not forwarded correctly (zero case)"); end
        if (alu_op1_sel_low !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_sel_low not forwarded correctly (zero case)"); end
        if (alu_op1_sel_zero !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op1_sel_zero not forwarded correctly (zero case)"); end
        if (alu_op2_sel_zero !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_sel_zero not forwarded correctly (zero case)"); end
        if (alu_op2_sel_bus !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_sel_bus not forwarded correctly (zero case)"); end
        if (alu_op2_sel_lq !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_op2_sel_lq not forwarded correctly (zero case)"); end
        if (alu_sel_op2_neg !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_sel_op2_neg not forwarded correctly (zero case)"); end
        if (alu_sel_op2_high !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_sel_op2_high not forwarded correctly (zero case)"); end
        
        $display("PASS: [REQ_CORE_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module alu_select_combined_tb;
    tb_REQ_OUTPUT_ENABLES u_REQ_OUTPUT_ENABLES();
    tb_REQ_OPERAND_SELECTS u_REQ_OPERAND_SELECTS();
    tb_REQ_CORE_FLAGS u_REQ_CORE_FLAGS();

    initial begin
        wait (u_REQ_OUTPUT_ENABLES.__req_done && u_REQ_OPERAND_SELECTS.__req_done && u_REQ_CORE_FLAGS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
