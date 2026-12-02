`timescale 1ns/1ps

module tb_alu_select;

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

// Task to apply stimulus and check all outputs
task check_all;
    input [16:0] stimulus;
    input [16:0] expected;
    input [255:0] test_name;
    begin
        {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe,
         ctl_alu_op1_oe, ctl_alu_bs_oe, ctl_alu_op1_sel_bus,
         ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero, ctl_alu_op2_sel_zero,
         ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq, ctl_alu_sel_op2_neg,
         ctl_alu_sel_op2_high, ctl_alu_core_R, ctl_alu_core_V,
         ctl_alu_core_S} = stimulus;
        
        #1; // Allow combinational logic to settle
        
        if ({alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe,
             alu_op1_oe, alu_bs_oe, alu_op1_sel_bus,
             alu_op1_sel_low, alu_op1_sel_zero, alu_op2_sel_zero,
             alu_op2_sel_bus, alu_op2_sel_lq, alu_sel_op2_neg,
             alu_sel_op2_high, alu_core_R, alu_core_V,
             alu_core_S} !== expected) begin
            $fatal(1, "FAIL: %s - Expected %h, got %h", test_name, expected,
                   {alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe,
                    alu_op1_oe, alu_bs_oe, alu_op1_sel_bus,
                    alu_op1_sel_low, alu_op1_sel_zero, alu_op2_sel_zero,
                    alu_op2_sel_bus, alu_op2_sel_lq, alu_sel_op2_neg,
                    alu_sel_op2_high, alu_core_R, alu_core_V,
                    alu_core_S});
        end
    end
endtask

// Task to test individual output enable signals
task test_output_enable;
    input integer bit_index;
    input integer value;
    input [255:0] test_name;
    reg [16:0] stim;
    reg [16:0] exp;
    begin
        stim = 17'h0;
        exp = 17'h0;
        stim[bit_index] = value;
        exp[bit_index] = value;
        check_all(stim, exp, test_name);
    end
endtask

// Task to test individual operand select signals
task test_operand_select;
    input integer bit_index;
    input integer value;
    input [255:0] test_name;
    reg [16:0] stim;
    reg [16:0] exp;
    begin
        stim = 17'h0;
        exp = 17'h0;
        stim[bit_index] = value;
        exp[bit_index] = value;
        check_all(stim, exp, test_name);
    end
endtask

// Task to test individual core flag signals
task test_core_flag;
    input integer bit_index;
    input integer value;
    input [255:0] test_name;
    reg [16:0] stim;
    reg [16:0] exp;
    begin
        stim = 17'h0;
        exp = 17'h0;
        stim[bit_index] = value;
        exp[bit_index] = value;
        check_all(stim, exp, test_name);
    end
endtask

// Main test sequence
initial begin
    // Initialize all inputs to 0
    {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe,
     ctl_alu_op1_oe, ctl_alu_bs_oe, ctl_alu_op1_sel_bus,
     ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero, ctl_alu_op2_sel_zero,
     ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq, ctl_alu_sel_op2_neg,
     ctl_alu_sel_op2_high, ctl_alu_core_R, ctl_alu_core_V,
     ctl_alu_core_S} = 17'h0;
    
    // Test output enable signals [REQ_OUTPUT_ENABLES]
    test_output_enable(0, 0, "alu_oe_0 [REQ_OUTPUT_ENABLES]");
    test_output_enable(0, 1, "alu_oe_1 [REQ_OUTPUT_ENABLES]");
    test_output_enable(1, 0, "alu_shift_oe_0 [REQ_OUTPUT_ENABLES]");
    test_output_enable(1, 1, "alu_shift_oe_1 [REQ_OUTPUT_ENABLES]");
    test_output_enable(2, 0, "alu_op2_oe_0 [REQ_OUTPUT_ENABLES]");
    test_output_enable(2, 1, "alu_op2_oe_1 [REQ_OUTPUT_ENABLES]");
    test_output_enable(3, 0, "alu_res_oe_0 [REQ_OUTPUT_ENABLES]");
    test_output_enable(3, 1, "alu_res_oe_1 [REQ_OUTPUT_ENABLES]");
    test_output_enable(4, 0, "alu_op1_oe_0 [REQ_OUTPUT_ENABLES]");
    test_output_enable(4, 1, "alu_op1_oe_1 [REQ_OUTPUT_ENABLES]");
    test_output_enable(5, 0, "alu_bs_oe_0 [REQ_OUTPUT_ENABLES]");
    test_output_enable(5, 1, "alu_bs_oe_1 [REQ_OUTPUT_ENABLES]");
    
    // Test operand select signals [REQ_OPERAND_SELECTS]
    test_operand_select(6, 0, "alu_op1_sel_bus_0 [REQ_OPERAND_SELECTS]");
    test_operand_select(6, 1, "alu_op1_sel_bus_1 [REQ_OPERAND_SELECTS]");
    test_operand_select(7, 0, "alu_op1_sel_low_0 [REQ_OPERAND_SELECTS]");
    test_operand_select(7, 1, "alu_op1_sel_low_1 [REQ_OPERAND_SELECTS]");
    test_operand_select(8, 0, "alu_op1_sel_zero_0 [REQ_OPERAND_SELECTS]");
    test_operand_select(8, 1, "alu_op1_sel_zero_1 [REQ_OPERAND_SELECTS]");
    test_operand_select(9, 0, "alu_op2_sel_zero_0 [REQ_OPERAND_SELECTS]");
    test_operand_select(9, 1, "alu_op2_sel_zero_1 [REQ_OPERAND_SELECTS]");
    test_operand_select(10, 0, "alu_op2_sel_bus_0 [REQ_OPERAND_SELECTS]");
    test_operand_select(10, 1, "alu_op2_sel_bus_1 [REQ_OPERAND_SELECTS]");
    test_operand_select(11, 0, "alu_op2_sel_lq_0 [REQ_OPERAND_SELECTS]");
    test_operand_select(11, 1, "alu_op2_sel_lq_1 [REQ_OPERAND_SELECTS]");
    test_operand_select(12, 0, "alu_sel_op2_neg_0 [REQ_OPERAND_SELECTS]");
    test_operand_select(12, 1, "alu_sel_op2_neg_1 [REQ_OPERAND_SELECTS]");
    test_operand_select(13, 0, "alu_sel_op2_high_0 [REQ_OPERAND_SELECTS]");
    test_operand_select(13, 1, "alu_sel_op2_high_1 [REQ_OPERAND_SELECTS]");
    
    // Test core flags [REQ_CORE_FLAGS]
    test_core_flag(14, 0, "alu_core_r_0 [REQ_CORE_FLAGS]");
    test_core_flag(14, 1, "alu_core_r_1 [REQ_CORE_FLAGS]");
    test_core_flag(15, 0, "alu_core_v_0 [REQ_CORE_FLAGS]");
    test_core_flag(15, 1, "alu_core_v_1 [REQ_CORE_FLAGS]");
    test_core_flag(16, 0, "alu_core_s_0 [REQ_CORE_FLAGS]");
    test_core_flag(16, 1, "alu_core_s_1 [REQ_CORE_FLAGS]");
    
    // Test all low [REQ_OUTPUT_ENABLES][REQ_OPERAND_SELECTS][REQ_CORE_FLAGS]
    check_all(17'h0, 17'h0, "all_low [REQ_OUTPUT_ENABLES][REQ_OPERAND_SELECTS][REQ_CORE_FLAGS]");
    
    // Test all high [REQ_OUTPUT_ENABLES][REQ_OPERAND_SELECTS][REQ_CORE_FLAGS]
    check_all(17'h1FFFF, 17'h1FFFF, "all_high [REQ_OUTPUT_ENABLES][REQ_OPERAND_SELECTS][REQ_CORE_FLAGS]");
    
    // Test alternating pattern 0 [REQ_OUTPUT_ENABLES][REQ_OPERAND_SELECTS][REQ_CORE_FLAGS]
    check_all(17'h15555, 17'h15555, "alternating_0 [REQ_OUTPUT_ENABLES][REQ_OPERAND_SELECTS][REQ_CORE_FLAGS]");
    
    // Test alternating pattern 1 [REQ_OUTPUT_ENABLES][REQ_OPERAND_SELECTS][REQ_CORE_FLAGS]
    check_all(17'h0AAAA, 17'h0AAAA, "alternating_1 [REQ_OUTPUT_ENABLES][REQ_OPERAND_SELECTS][REQ_CORE_FLAGS]");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
