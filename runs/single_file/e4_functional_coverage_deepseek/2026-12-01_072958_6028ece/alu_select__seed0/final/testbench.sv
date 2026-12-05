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
    input [16:0] stimulus; // 17 input bits
    input [16:0] expected; // 17 output bits
    input [31:0] test_id;
    begin
        // Apply stimulus
        {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, 
         ctl_alu_op1_oe, ctl_alu_bs_oe, ctl_alu_op1_sel_bus, ctl_alu_op1_sel_low,
         ctl_alu_op1_sel_zero, ctl_alu_op2_sel_zero, ctl_alu_op2_sel_bus,
         ctl_alu_op2_sel_lq, ctl_alu_sel_op2_neg, ctl_alu_sel_op2_high,
         ctl_alu_core_R, ctl_alu_core_V, ctl_alu_core_S} = stimulus;
        
        #1; // Small delay for combinational logic to settle
        
        // Check all outputs
        if ({alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, alu_op1_oe, alu_bs_oe,
             alu_op1_sel_bus, alu_op1_sel_low, alu_op1_sel_zero, alu_op2_sel_zero,
             alu_op2_sel_bus, alu_op2_sel_lq, alu_sel_op2_neg, alu_sel_op2_high,
             alu_core_R, alu_core_V, alu_core_S} !== expected) begin
            $fatal(1, "FAIL: Test %0d - Output mismatch. Expected %b, got %b", 
                   test_id, expected, 
                   {alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, alu_op1_oe, alu_bs_oe,
                    alu_op1_sel_bus, alu_op1_sel_low, alu_op1_sel_zero, alu_op2_sel_zero,
                    alu_op2_sel_bus, alu_op2_sel_lq, alu_sel_op2_neg, alu_sel_op2_high,
                    alu_core_R, alu_core_V, alu_core_S});
        end
    end
endtask

// Test procedure
initial begin
    // Initialize all inputs to 0
    {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, 
     ctl_alu_op1_oe, ctl_alu_bs_oe, ctl_alu_op1_sel_bus, ctl_alu_op1_sel_low,
     ctl_alu_op1_sel_zero, ctl_alu_op2_sel_zero, ctl_alu_op2_sel_bus,
     ctl_alu_op2_sel_lq, ctl_alu_sel_op2_neg, ctl_alu_sel_op2_high,
     ctl_alu_core_R, ctl_alu_core_V, ctl_alu_core_S} = 17'b0;
    
    // Test [REQ_OUTPUT_ENABLES] - Individual output enable signals
    // Test alu_oe = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 1);
    // Test alu_oe = 1
    check_all(17'b10000000000000000, 17'b10000000000000000, 2);
    // Test alu_shift_oe = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 3);
    // Test alu_shift_oe = 1
    check_all(17'b01000000000000000, 17'b01000000000000000, 4);
    // Test alu_op2_oe = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 5);
    // Test alu_op2_oe = 1
    check_all(17'b00100000000000000, 17'b00100000000000000, 6);
    // Test alu_res_oe = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 7);
    // Test alu_res_oe = 1
    check_all(17'b00010000000000000, 17'b00010000000000000, 8);
    // Test alu_op1_oe = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 9);
    // Test alu_op1_oe = 1
    check_all(17'b00001000000000000, 17'b00001000000000000, 10);
    // Test alu_bs_oe = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 11);
    // Test alu_bs_oe = 1
    check_all(17'b00000100000000000, 17'b00000100000000000, 12);
    
    // Test [REQ_OPERAND_SELECTS] - Individual operand select signals
    // Test alu_op1_sel_bus = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 13);
    // Test alu_op1_sel_bus = 1
    check_all(17'b00000010000000000, 17'b00000010000000000, 14);
    // Test alu_op1_sel_low = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 15);
    // Test alu_op1_sel_low = 1
    check_all(17'b00000001000000000, 17'b00000001000000000, 16);
    // Test alu_op1_sel_zero = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 17);
    // Test alu_op1_sel_zero = 1
    check_all(17'b00000000100000000, 17'b00000000100000000, 18);
    // Test alu_op2_sel_zero = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 19);
    // Test alu_op2_sel_zero = 1
    check_all(17'b00000000010000000, 17'b00000000010000000, 20);
    // Test alu_op2_sel_bus = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 21);
    // Test alu_op2_sel_bus = 1
    check_all(17'b00000000001000000, 17'b00000000001000000, 22);
    // Test alu_op2_sel_lq = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 23);
    // Test alu_op2_sel_lq = 1
    check_all(17'b00000000000100000, 17'b00000000000100000, 24);
    // Test alu_sel_op2_neg = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 25);
    // Test alu_sel_op2_neg = 1
    check_all(17'b00000000000010000, 17'b00000000000010000, 26);
    // Test alu_sel_op2_high = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 27);
    // Test alu_sel_op2_high = 1
    check_all(17'b00000000000001000, 17'b00000000000001000, 28);
    
    // Test [REQ_CORE_FLAGS] - Individual core flag signals
    // Test alu_core_R = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 29);
    // Test alu_core_R = 1
    check_all(17'b00000000000000100, 17'b00000000000000100, 30);
    // Test alu_core_V = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 31);
    // Test alu_core_V = 1
    check_all(17'b00000000000000010, 17'b00000000000000010, 32);
    // Test alu_core_S = 0
    check_all(17'b00000000000000000, 17'b00000000000000000, 33);
    // Test alu_core_S = 1
    check_all(17'b00000000000000001, 17'b00000000000000001, 34);
    
    // Test all_low scenario
    check_all(17'b00000000000000000, 17'b00000000000000000, 35);
    
    // Test all_high scenario
    check_all(17'b11111111111111111, 17'b11111111111111111, 36);
    
    // Test alternating_0 scenario (even bits 1, odd bits 0)
    check_all(17'b10101010101010101, 17'b10101010101010101, 37);
    
    // Test alternating_1 scenario (even bits 0, odd bits 1)
    check_all(17'b01010101010101010, 17'b01010101010101010, 38);
    
    // Additional combined tests for output enables
    // Test all output enables high
    check_all(17'b11111100000000000, 17'b11111100000000000, 39);
    // Test all output enables low
    check_all(17'b00000000000000000, 17'b00000000000000000, 40);
    
    // Additional combined tests for operand selects
    // Test all operand selects high
    check_all(17'b00000011111111000, 17'b00000011111111000, 41);
    // Test all operand selects low
    check_all(17'b00000000000000000, 17'b00000000000000000, 42);
    
    // Additional combined tests for core flags
    // Test all core flags high
    check_all(17'b00000000000000111, 17'b00000000000000111, 43);
    // Test all core flags low
    check_all(17'b00000000000000000, 17'b00000000000000000, 44);
    
    // Test mixed scenario
    check_all(17'b10101010101010101, 17'b10101010101010101, 45);
    check_all(17'b01010101010101010, 17'b01010101010101010, 46);
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
