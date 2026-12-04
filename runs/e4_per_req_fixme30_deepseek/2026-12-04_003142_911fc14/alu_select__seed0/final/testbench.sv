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
            #1; // Allow combinational logic to settle
            if (alu_oe !== expected[0])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_oe mismatch: expected %b, got %b", test_name, expected[0], alu_oe); end
            if (alu_shift_oe !== expected[1])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_shift_oe mismatch: expected %b, got %b", test_name, expected[1], alu_shift_oe); end
            if (alu_op2_oe !== expected[2])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_op2_oe mismatch: expected %b, got %b", test_name, expected[2], alu_op2_oe); end
            if (alu_res_oe !== expected[3])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_res_oe mismatch: expected %b, got %b", test_name, expected[3], alu_res_oe); end
            if (alu_op1_oe !== expected[4])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_op1_oe mismatch: expected %b, got %b", test_name, expected[4], alu_op1_oe); end
            if (alu_bs_oe !== expected[5])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_bs_oe mismatch: expected %b, got %b", test_name, expected[5], alu_bs_oe); end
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
    
    // Task to check all other signals are forwarded correctly
    task check_other_signals;
        input [10:0] expected;
        input [127:0] test_name;
        begin
            #1;
            if (alu_op1_sel_bus !== expected[0])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_op1_sel_bus mismatch", test_name); end
            if (alu_op1_sel_low !== expected[1])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_op1_sel_low mismatch", test_name); end
            if (alu_op1_sel_zero !== expected[2])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_op1_sel_zero mismatch", test_name); end
            if (alu_op2_sel_zero !== expected[3])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_op2_sel_zero mismatch", test_name); end
            if (alu_op2_sel_bus !== expected[4])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_op2_sel_bus mismatch", test_name); end
            if (alu_op2_sel_lq !== expected[5])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_op2_sel_lq mismatch", test_name); end
            if (alu_sel_op2_neg !== expected[6])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_sel_op2_neg mismatch", test_name); end
            if (alu_sel_op2_high !== expected[7])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_sel_op2_high mismatch", test_name); end
            if (alu_core_R !== expected[8])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_core_R mismatch", test_name); end
            if (alu_core_V !== expected[9])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_core_V mismatch", test_name); end
            if (alu_core_S !== expected[10])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %0s - alu_core_S mismatch", test_name); end
        end
    endtask
    
    initial begin
        // Initialize all signals
        set_controls(6'b000000, 11'b00000000000);
        #1;
        
        // Test alu_oe_0
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "alu_oe_0");
        check_other_signals(11'b00000000000, "alu_oe_0");
        
        // Test alu_oe_1
        set_controls(6'b000001, 11'b00000000000);
        check_output_enables(6'b000001, "alu_oe_1");
        check_other_signals(11'b00000000000, "alu_oe_1");
        
        // Test alu_shift_oe_0
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "alu_shift_oe_0");
        check_other_signals(11'b00000000000, "alu_shift_oe_0");
        
        // Test alu_shift_oe_1
        set_controls(6'b000010, 11'b00000000000);
        check_output_enables(6'b000010, "alu_shift_oe_1");
        check_other_signals(11'b00000000000, "alu_shift_oe_1");
        
        // Test alu_op2_oe_0
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "alu_op2_oe_0");
        check_other_signals(11'b00000000000, "alu_op2_oe_0");
        
        // Test alu_op2_oe_1
        set_controls(6'b000100, 11'b00000000000);
        check_output_enables(6'b000100, "alu_op2_oe_1");
        check_other_signals(11'b00000000000, "alu_op2_oe_1");
        
        // Test alu_res_oe_0
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "alu_res_oe_0");
        check_other_signals(11'b00000000000, "alu_res_oe_0");
        
        // Test alu_res_oe_1
        set_controls(6'b001000, 11'b00000000000);
        check_output_enables(6'b001000, "alu_res_oe_1");
        check_other_signals(11'b00000000000, "alu_res_oe_1");
        
        // Test alu_op1_oe_0
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "alu_op1_oe_0");
        check_other_signals(11'b00000000000, "alu_op1_oe_0");
        
        // Test alu_op1_oe_1
        set_controls(6'b010000, 11'b00000000000);
        check_output_enables(6'b010000, "alu_op1_oe_1");
        check_other_signals(11'b00000000000, "alu_op1_oe_1");
        
        // Test alu_bs_oe_0
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "alu_bs_oe_0");
        check_other_signals(11'b00000000000, "alu_bs_oe_0");
        
        // Test alu_bs_oe_1
        set_controls(6'b100000, 11'b00000000000);
        check_output_enables(6'b100000, "alu_bs_oe_1");
        check_other_signals(11'b00000000000, "alu_bs_oe_1");
        
        // Test all_low
        set_controls(6'b000000, 11'b00000000000);
        check_output_enables(6'b000000, "all_low");
        check_other_signals(11'b00000000000, "all_low");
        
        // Test all_high
        set_controls(6'b111111, 11'b11111111111);
        check_output_enables(6'b111111, "all_high");
        check_other_signals(11'b11111111111, "all_high");
        
        // Test alternating_0 (even bits set)
        set_controls(6'b010101, 11'b01010101010);
        check_output_enables(6'b010101, "alternating_0");
        check_other_signals(11'b01010101010, "alternating_0");
        
        // Test alternating_1 (odd bits set)
        set_controls(6'b101010, 11'b10101010101);
        check_output_enables(6'b101010, "alternating_1");
        check_other_signals(11'b10101010101, "alternating_1");
        
        $display("PASS: [REQ_OUTPUT_ENABLES]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_SELECTS =====
module tb_REQ_OPERAND_SELECTS;
    reg __req_done = 1'b0;
    // DUT signals
    logic ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe;
    logic ctl_alu_op1_oe, ctl_alu_bs_oe;
    logic ctl_alu_op1_sel_bus, ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero;
    logic ctl_alu_op2_sel_zero, ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq;
    logic ctl_alu_sel_op2_neg, ctl_alu_sel_op2_high;
    logic ctl_alu_core_R, ctl_alu_core_V, ctl_alu_core_S;
    
    logic alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, alu_op1_oe, alu_bs_oe;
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
    
    // Task to check all operand select outputs
    task check_operand_selects;
        input [15:0] expected;
        input string scenario;
        begin
            #1; // Allow combinational logic to settle
            if (alu_op1_sel_bus !== expected[0])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_sel_bus mismatch (expected %0d, got %0d)", scenario, expected[0], alu_op1_sel_bus); end
            if (alu_op1_sel_low !== expected[1])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_sel_low mismatch (expected %0d, got %0d)", scenario, expected[1], alu_op1_sel_low); end
            if (alu_op1_sel_zero !== expected[2])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_sel_zero mismatch (expected %0d, got %0d)", scenario, expected[2], alu_op1_sel_zero); end
            if (alu_op2_sel_zero !== expected[3])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_sel_zero mismatch (expected %0d, got %0d)", scenario, expected[3], alu_op2_sel_zero); end
            if (alu_op2_sel_bus !== expected[4])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_sel_bus mismatch (expected %0d, got %0d)", scenario, expected[4], alu_op2_sel_bus); end
            if (alu_op2_sel_lq !== expected[5])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_sel_lq mismatch (expected %0d, got %0d)", scenario, expected[5], alu_op2_sel_lq); end
            if (alu_sel_op2_neg !== expected[6])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_sel_op2_neg mismatch (expected %0d, got %0d)", scenario, expected[6], alu_sel_op2_neg); end
            if (alu_sel_op2_high !== expected[7])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_sel_op2_high mismatch (expected %0d, got %0d)", scenario, expected[7], alu_sel_op2_high); end
        end
    endtask
    
    // Task to set all operand select inputs
    task set_operand_selects;
        input [15:0] values;
        begin
            ctl_alu_op1_sel_bus = values[0];
            ctl_alu_op1_sel_low = values[1];
            ctl_alu_op1_sel_zero = values[2];
            ctl_alu_op2_sel_zero = values[3];
            ctl_alu_op2_sel_bus = values[4];
            ctl_alu_op2_sel_lq = values[5];
            ctl_alu_sel_op2_neg = values[6];
            ctl_alu_sel_op2_high = values[7];
        end
    endtask
    
    // Task to set all other control signals to known values
    task set_other_signals;
        begin
            ctl_alu_oe = 0;
            ctl_alu_shift_oe = 0;
            ctl_alu_op2_oe = 0;
            ctl_alu_res_oe = 0;
            ctl_alu_op1_oe = 0;
            ctl_alu_bs_oe = 0;
            ctl_alu_core_R = 0;
            ctl_alu_core_V = 0;
            ctl_alu_core_S = 0;
        end
    endtask
    
    // Task to check all other outputs are also forwarded correctly
    task check_other_outputs;
        begin
            #1;
            if (alu_oe !== ctl_alu_oe)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_oe mismatch"); end
            if (alu_shift_oe !== ctl_alu_shift_oe)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_shift_oe mismatch"); end
            if (alu_op2_oe !== ctl_alu_op2_oe)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_oe mismatch"); end
            if (alu_res_oe !== ctl_alu_res_oe)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_res_oe mismatch"); end
            if (alu_op1_oe !== ctl_alu_op1_oe)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_oe mismatch"); end
            if (alu_bs_oe !== ctl_alu_bs_oe)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_bs_oe mismatch"); end
            if (alu_core_R !== ctl_alu_core_R)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_R mismatch"); end
            if (alu_core_V !== ctl_alu_core_V)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_V mismatch"); end
            if (alu_core_S !== ctl_alu_core_S)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_S mismatch"); end
        end
    endtask
    
    initial begin
        // Initialize all signals
        set_other_signals();
        set_operand_selects(16'h0000);
        #1;
        
        // Test individual signal scenarios
        // alu_op1_sel_bus_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_op1_sel_bus_0");
        
        // alu_op1_sel_bus_1
        set_operand_selects(16'h0001);
        check_operand_selects(16'h0001, "alu_op1_sel_bus_1");
        
        // alu_op1_sel_low_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_op1_sel_low_0");
        
        // alu_op1_sel_low_1
        set_operand_selects(16'h0002);
        check_operand_selects(16'h0002, "alu_op1_sel_low_1");
        
        // alu_op1_sel_zero_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_op1_sel_zero_0");
        
        // alu_op1_sel_zero_1
        set_operand_selects(16'h0004);
        check_operand_selects(16'h0004, "alu_op1_sel_zero_1");
        
        // alu_op2_sel_zero_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_op2_sel_zero_0");
        
        // alu_op2_sel_zero_1
        set_operand_selects(16'h0008);
        check_operand_selects(16'h0008, "alu_op2_sel_zero_1");
        
        // alu_op2_sel_bus_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_op2_sel_bus_0");
        
        // alu_op2_sel_bus_1
        set_operand_selects(16'h0010);
        check_operand_selects(16'h0010, "alu_op2_sel_bus_1");
        
        // alu_op2_sel_lq_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_op2_sel_lq_0");
        
        // alu_op2_sel_lq_1
        set_operand_selects(16'h0020);
        check_operand_selects(16'h0020, "alu_op2_sel_lq_1");
        
        // alu_sel_op2_neg_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_sel_op2_neg_0");
        
        // alu_sel_op2_neg_1
        set_operand_selects(16'h0040);
        check_operand_selects(16'h0040, "alu_sel_op2_neg_1");
        
        // alu_sel_op2_high_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_sel_op2_high_0");
        
        // alu_sel_op2_high_1
        set_operand_selects(16'h0080);
        check_operand_selects(16'h0080, "alu_sel_op2_high_1");
        
        // all_low
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "all_low");
        
        // all_high
        set_operand_selects(16'h00FF);
        check_operand_selects(16'h00FF, "all_high");
        
        // alternating_0 (even bits set)
        set_operand_selects(16'h0055);
        check_operand_selects(16'h0055, "alternating_0");
        
        // alternating_1 (odd bits set)
        set_operand_selects(16'h00AA);
        check_operand_selects(16'h00AA, "alternating_1");
        
        // Check other outputs are also forwarded correctly
        // Set all other signals to 1 and verify
        ctl_alu_oe = 1;
        ctl_alu_shift_oe = 1;
        ctl_alu_op2_oe = 1;
        ctl_alu_res_oe = 1;
        ctl_alu_op1_oe = 1;
        ctl_alu_bs_oe = 1;
        ctl_alu_core_R = 1;
        ctl_alu_core_V = 1;
        ctl_alu_core_S = 1;
        check_other_outputs();
        
        // Set all other signals to 0 and verify
        set_other_signals();
        check_other_outputs();
        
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
        input string scenario;
        begin
            #1; // Allow combinational logic to settle
            if (alu_core_R !== expected[0])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %s: alu_core_R expected %b, got %b", 
                       scenario, expected[0], alu_core_R); end
            if (alu_core_V !== expected[1])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %s: alu_core_V expected %b, got %b", 
                       scenario, expected[1], alu_core_V); end
            if (alu_core_S !== expected[2])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] %s: alu_core_S expected %b, got %b", 
                       scenario, expected[2], alu_core_S); end
        end
    endtask
    
    // Task to set all inputs and check
    task set_and_check;
        input [2:0] core_flags;
        input string scenario;
        begin
            // Set all other inputs to known values
            ctl_alu_oe = 0;
            ctl_alu_shift_oe = 0;
            ctl_alu_op2_oe = 0;
            ctl_alu_res_oe = 0;
            ctl_alu_op1_oe = 0;
            ctl_alu_bs_oe = 0;
            ctl_alu_op1_sel_bus = 0;
            ctl_alu_op1_sel_low = 0;
            ctl_alu_op1_sel_zero = 0;
            ctl_alu_op2_sel_zero = 0;
            ctl_alu_op2_sel_bus = 0;
            ctl_alu_op2_sel_lq = 0;
            ctl_alu_sel_op2_neg = 0;
            ctl_alu_sel_op2_high = 0;
            
            // Set core flags
            ctl_alu_core_R = core_flags[0];
            ctl_alu_core_V = core_flags[1];
            ctl_alu_core_S = core_flags[2];
            
            check_core_flags(core_flags, scenario);
        end
    endtask
    
    initial begin
        // Test scenario: alu_core_r_0
        set_and_check(3'b000, "alu_core_r_0");
        
        // Test scenario: alu_core_r_1
        set_and_check(3'b001, "alu_core_r_1");
        
        // Test scenario: alu_core_v_0
        set_and_check(3'b000, "alu_core_v_0");
        
        // Test scenario: alu_core_v_1
        set_and_check(3'b010, "alu_core_v_1");
        
        // Test scenario: alu_core_s_0
        set_and_check(3'b000, "alu_core_s_0");
        
        // Test scenario: alu_core_s_1
        set_and_check(3'b100, "alu_core_s_1");
        
        // Test scenario: all_low
        set_and_check(3'b000, "all_low");
        
        // Test scenario: all_high
        set_and_check(3'b111, "all_high");
        
        // Test scenario: alternating_0 (R=0, V=1, S=0)
        set_and_check(3'b010, "alternating_0");
        
        // Test scenario: alternating_1 (R=1, V=0, S=1)
        set_and_check(3'b101, "alternating_1");
        
        // All checks passed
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
